#include "http_worker_pool.hpp"
#include "cp1251_transcoder.hpp"

#include <curl/curl.h>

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
    size_t count = (numThreads < 2) ? 2 : numThreads;
    lanes_.clear();
    lanes_.reserve(count);
    for (size_t i = 0; i < count; ++i)
    {
        lanes_.push_back(std::make_unique<WorkerLane>());
    }
    for (size_t i = 0; i < count; ++i)
    {
        lanes_[i]->thread = std::thread(&HttpWorkerPool::workerLoop, this, i);
    }
}

void HttpWorkerPool::stop()
{
    if (!running_.exchange(false))
    {
        return;
    }
    for (auto &lane : lanes_)
    {
        lane->cv.notify_all();
    }
    for (auto &lane : lanes_)
    {
        if (lane->thread.joinable())
        {
            lane->thread.join();
        }
    }
    lanes_.clear();
    curl_global_cleanup();
}

uint64_t HttpWorkerPool::enqueueRequest(AsyncHttpRequest &&req)
{
    uint64_t id = nextRequestId_.fetch_add(1);
    req.requestId = id;
    if (req.httpMethod.empty())
    {
        req.httpMethod = "POST";
    }
    if (req.endpoint.empty())
    {
        req.endpoint = "/health";
    }
    else if (req.endpoint.front() != '/')
    {
        req.endpoint.insert(req.endpoint.begin(), '/');
    }

    if (lanes_.empty())
    {
        return 0;
    }

    // Lane 0 is the ordered causal mutation lane (all POST/PUT/DELETE writes execute in strict FIFO order);
    // Lanes 1..N-1 handle concurrent GET reads over persistent HTTP/1.1 keep-alive connections.
    size_t targetLane = 0;
    if (req.httpMethod == "GET" && lanes_.size() > 1)
    {
        uint64_t rr = nextReadRobin_.fetch_add(1);
        targetLane = 1 + static_cast<size_t>(rr % (lanes_.size() - 1));
    }

    auto &lane = *lanes_[targetLane];
    {
        std::lock_guard<std::mutex> lock(lane.mutex);
        lane.queue.push(std::move(req));
    }
    lane.cv.notify_one();
    return id;
}

AsyncHttpResponse HttpWorkerPool::performSyncRequest(
    const std::string &httpMethod,
    const std::string &endpoint,
    const std::string &payloadCp1251)
{
    AsyncHttpRequest req;
    req.requestId = nextRequestId_.fetch_add(1);
    req.httpMethod = httpMethod.empty() ? "GET" : httpMethod;
    req.endpoint = (!endpoint.empty() && endpoint.front() == '/') ? endpoint : ("/" + endpoint);
    req.payloadCp1251 = payloadCp1251;
    return performCurlRequest(req, nullptr);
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

size_t HttpWorkerPool::pendingCount()
{
    size_t queued = 0;
    for (auto &lane : lanes_)
    {
        std::lock_guard<std::mutex> lock(lane->mutex);
        queued += lane->queue.size();
    }
    return queued + inFlight_.load();
}

void HttpWorkerPool::workerLoop(size_t laneIdx)
{
    CURL *persistentCurl = curl_easy_init();
    auto &lane = *lanes_[laneIdx];

    while (running_.load() || true)
    {
        AsyncHttpRequest req;
        {
            std::unique_lock<std::mutex> lock(lane.mutex);
            lane.cv.wait(lock, [&]() { return !running_.load() || !lane.queue.empty(); });
            if (!running_.load() && lane.queue.empty())
            {
                break;
            }
            req = std::move(lane.queue.front());
            lane.queue.pop();
            inFlight_.fetch_add(1);
        }

        AsyncHttpResponse resp = performCurlRequest(req, persistentCurl);
        inFlight_.fetch_sub(1);

        if (!resp.pawnCallback.empty())
        {
            std::lock_guard<std::mutex> lock(respMutex_);
            respQueue_.push(std::move(resp));
        }
    }

    if (persistentCurl != nullptr)
    {
        curl_easy_cleanup(persistentCurl);
    }
}

AsyncHttpResponse HttpWorkerPool::performCurlRequest(const AsyncHttpRequest &req, void *reusableCurlHandle)
{
    AsyncHttpResponse out;
    out.requestId = req.requestId;
    out.playerId = req.playerId;
    out.sessionToken = req.sessionToken;
    out.endpoint = req.endpoint;
    out.pawnCallback = req.pawnCallback;
    out.hasCustomArgs = req.hasCustomArgs;
    out.customArgs = req.customArgs;

    // Transcode Windows-1251 Pawn payload to UTF-8 JSON for sarpEngine
    std::string utf8Body = Cp1251ToUtf8(req.payloadCp1251);
    if (!utf8Body.empty() && req.httpMethod != "GET")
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

    bool ownsCurl = false;
    CURL *curl = static_cast<CURL *>(reusableCurlHandle);
    if (curl != nullptr)
    {
        curl_easy_reset(curl);
    }
    else
    {
        curl = curl_easy_init();
        ownsCurl = true;
    }

    if (curl == nullptr)
    {
        out.httpStatus = 500;
        out.bodyCp1251 = "{\"ok\":false,\"error\":\"CURL_INIT_FAILED\"}";
        out.parsedJson = nlohmann::json::object({{"ok", false}, {"error", "CURL_INIT_FAILED"}});
        return out;
    }

    // Strip redundant /api/v1 prefix if baseUrl_ already ends with /api/v1
    std::string cleanEndpoint = req.endpoint;
    const std::string apiPrefix = "/api/v1";
    if (baseUrl_.size() >= apiPrefix.size() &&
        baseUrl_.compare(baseUrl_.size() - apiPrefix.size(), apiPrefix.size(), apiPrefix) == 0 &&
        cleanEndpoint.compare(0, apiPrefix.size(), apiPrefix) == 0)
    {
        std::string tail = cleanEndpoint.substr(apiPrefix.size());
        cleanEndpoint = tail.empty() ? std::string(1, '/') : std::move(tail);
    }

    std::string fullUrl = baseUrl_ + cleanEndpoint;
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
    curl_easy_setopt(curl, CURLOPT_TCP_KEEPALIVE, 1L);
    curl_easy_setopt(curl, CURLOPT_WRITEFUNCTION, curlWriteCallback);
    curl_easy_setopt(curl, CURLOPT_WRITEDATA, &utf8RespBody);

    if (req.httpMethod == "GET")
    {
        curl_easy_setopt(curl, CURLOPT_HTTPGET, 1L);
    }
    else if (req.httpMethod == "POST")
    {
        curl_easy_setopt(curl, CURLOPT_POST, 1L);
        curl_easy_setopt(curl, CURLOPT_POSTFIELDS, utf8Body.c_str());
        curl_easy_setopt(curl, CURLOPT_POSTFIELDSIZE, static_cast<long>(utf8Body.size()));
    }
    else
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
        out.parsedJson = nlohmann::json::parse(utf8RespBody, nullptr, false);
        if (out.parsedJson.is_discarded())
        {
            out.parsedJson = nlohmann::json::object();
        }
        out.bodyCp1251 = Utf8ToCp1251(utf8RespBody);
    }
    else
    {
        out.httpStatus = 503;
        out.parsedJson = nlohmann::json::object({
            {"ok", false},
            {"error", "ENGINE_BRIDGE_UNREACHABLE"},
            {"details", curl_easy_strerror(res)}
        });
        out.bodyCp1251 = Utf8ToCp1251(out.parsedJson.dump());
    }

    curl_slist_free_all(headers);
    if (ownsCurl)
    {
        curl_easy_cleanup(curl);
    }
    return out;
}

} // namespace sarp::bridge
