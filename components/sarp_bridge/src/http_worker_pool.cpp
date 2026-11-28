#include "http_worker_pool.hpp"
#include "cp1251_transcoder.hpp"

#include <curl/curl.h>
#include <nlohmann/json.hpp>

namespace sarp::bridge
{

namespace
{
size_t curlWriteCallback(void *contents, size_t size, size_t nmemb, void *userp)
{
    size_t realSize = size * nmemb;
    auto *str = static_cast<std::string *>(userp);
    str->append(static_cast<const char *>(contents), realSize);
    return realSize;
}
} // namespace

HttpWorkerPool &HttpWorkerPool::instance()
{
    static HttpWorkerPool pool;
    return pool;
}

HttpWorkerPool::~HttpWorkerPool()
{
    stop();
}

void HttpWorkerPool::start(
    const std::string &baseUrl,
    const std::string &realmId,
    const std::string &bridgeSecret,
    size_t numThreads,
    int64_t timeoutMs)
{
    if (running_.load())
    {
        return;
    }

    curl_global_init(CURL_GLOBAL_ALL);
    baseUrl_ = baseUrl;
    if (!baseUrl_.empty() && baseUrl_.back() == '/')
    {
        baseUrl_.pop_back();
    }
    realmId_ = realmId.empty() ? "sa_main" : realmId;
    bridgeSecret_ = bridgeSecret;
    timeoutMs_ = (timeoutMs > 0) ? timeoutMs : 5000;

    running_.store(true);
    size_t count = (numThreads == 0) ? 4 : numThreads;
    workers_.reserve(count);
    for (size_t i = 0; i < count; ++i)
    {
        workers_.emplace_back(&HttpWorkerPool::workerLoop, this);
    }
}

void HttpWorkerPool::stop()
{
    if (!running_.exchange(false))
    {
        return;
    }
    reqCv_.notify_all();
    for (auto &t : workers_)
    {
        if (t.joinable())
        {
            t.join();
        }
    }
    workers_.clear();
    curl_global_cleanup();
}

uint64_t HttpWorkerPool::enqueueRequest(
    int32_t playerId,
    int32_t sessionToken,
    const std::string &httpMethod,
    const std::string &endpoint,
    const std::string &payloadCp1251,
    const std::string &pawnCallback)
{
    AsyncHttpRequest req;
    req.requestId = nextRequestId_.fetch_add(1);
    req.playerId = playerId;
    req.sessionToken = sessionToken;
    req.httpMethod = httpMethod.empty() ? "POST" : httpMethod;
    req.endpoint = (!endpoint.empty() && endpoint.front() == '/') ? endpoint : ("/" + endpoint);
    req.payloadCp1251 = payloadCp1251;
    req.pawnCallback = pawnCallback.empty() ? "OnEngineBridgeResponse" : pawnCallback;

    {
        std::lock_guard<std::mutex> lock(reqMutex_);
        reqQueue_.push(std::move(req));
    }
    reqCv_.notify_one();
    return nextRequestId_.load() - 1;
}

std::vector<AsyncHttpResponse> HttpWorkerPool::drainCompletedResponses(size_t maxBatch)
{
    std::vector<AsyncHttpResponse> batch;
    std::lock_guard<std::mutex> lock(respMutex_);
    while (!respQueue_.empty() && batch.size() < maxBatch)
    {
        batch.push_back(std::move(respQueue_.front()));
        respQueue_.pop();
    }
    return batch;
}

void HttpWorkerPool::workerLoop()
{
    while (running_.load())
    {
        AsyncHttpRequest req;
        {
            std::unique_lock<std::mutex> lock(reqMutex_);
            reqCv_.wait(lock, [this]() { return !running_.load() || !reqQueue_.empty(); });
            if (!running_.load() && reqQueue_.empty())
            {
                return;
            }
            req = std::move(reqQueue_.front());
            reqQueue_.pop();
        }

        AsyncHttpResponse resp = performCurlRequest(req);
        {
            std::lock_guard<std::mutex> lock(respMutex_);
            respQueue_.push(std::move(resp));
        }
    }
}

AsyncHttpResponse HttpWorkerPool::performCurlRequest(const AsyncHttpRequest &req)
{
    AsyncHttpResponse out;
    out.requestId = req.requestId;
    out.playerId = req.playerId;
    out.sessionToken = req.sessionToken;
    out.endpoint = req.endpoint;
    out.pawnCallback = req.pawnCallback;

    // Transcode Windows-1251 Pawn payload to UTF-8 JSON for sarpEngine
    std::string utf8Body = Cp1251ToUtf8(req.payloadCp1251);
    if (!utf8Body.empty())
    {
        auto parsed = nlohmann::json::parse(utf8Body, nullptr, false);
        if (!parsed.is_discarded() && parsed.is_object())
        {
            if (!parsed.contains("realm_id"))
            {
                parsed["realm_id"] = realmId_;
            }
            utf8Body = parsed.dump();
        }
    }

    CURL *curl = curl_easy_init();
    if (curl == nullptr)
    {
        out.httpStatus = 500;
        out.bodyCp1251 = "{\"ok\":false,\"error\":\"CURL_INIT_FAILED\"}";
        return out;
    }

    std::string fullUrl = baseUrl_ + req.endpoint;
    std::string utf8RespBody;

    struct curl_slist *headers = nullptr;
    headers = curl_slist_append(headers, "Content-Type: application/json; charset=utf-8");
    headers = curl_slist_append(headers, ("X-Realm-Id: " + realmId_).c_str());
    headers = curl_slist_append(headers, ("X-Bridge-Secret: " + bridgeSecret_).c_str());

    curl_easy_setopt(curl, CURLOPT_URL, fullUrl.c_str());
    curl_easy_setopt(curl, CURLOPT_HTTPHEADER, headers);
    curl_easy_setopt(curl, CURLOPT_TIMEOUT_MS, static_cast<long>(timeoutMs_));
    curl_easy_setopt(curl, CURLOPT_CONNECTTIMEOUT_MS, 2500L);
    curl_easy_setopt(curl, CURLOPT_NOSIGNAL, 1L);
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, curlWriteCallback);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, &utf8RespBody);

    if (req.httpMethod == "POST")
    {
        curl_easy_setopt(curl, CURLOPT_POST, 1L);
        curl_easy_setopt(curl, CURLOPT_POSTFIELDS, utf8Body.c_str());
        curl_easy_setopt(curl, CURLOPT_POSTFIELDSIZE, static_cast<long>(utf8Body.size()));
    }
    else if (req.httpMethod != "GET")
    {
        curl_easy_setopt(curl, CURLOPT_CUSTOMREQUEST, req.httpMethod.c_str());
        if (!utf8Body.empty())
        {
            curl_easy_setopt(curl, CURLOPT_POSTFIELDS, utf8Body.c_str());
            curl_easy_setopt(curl, CURLOPT_POSTFIELDSIZE, static_cast<long>(utf8Body.size()));
        }
    }

    CURLcode res = curl_easy_perform(curl);
    long statusCode = 0;
    if (res == CURLE_OK)
    {
        curl_easy_getinfo(curl, CURLINFO_RESPONSE_CODE, &statusCode);
        out.httpStatus = static_cast<int32_t>(statusCode);
        out.bodyCp1251 = Utf8ToCp1251(utf8RespBody);
    }
    else
    {
        out.httpStatus = 503;
        nlohmann::json errJson;
        errJson["ok"] = false;
        errJson["error"] = "ENGINE_BRIDGE_UNREACHABLE";
        errJson["details"] = curl_easy_strerror(res);
        out.bodyCp1251 = Utf8ToCp1251(errJson.dump());
    }

    curl_slist_free_all(headers);
    curl_easy_cleanup(curl);
    return out;
}

} // namespace sarp::bridge
