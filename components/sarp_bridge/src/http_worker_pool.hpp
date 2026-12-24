#pragma once

#include <nlohmann/json.hpp>

#include <atomic>
#include <condition_variable>
#include <cstdint>
#include <memory>
#include <mutex>
#include <queue>
#include <string>
#include <thread>
#include <vector>

namespace sarp::bridge
{

struct CallbackParam
{
    enum class Kind : uint8_t
    {
        Cell = 0,
        String = 1
    };

    Kind kind{Kind::Cell};
    int32_t cellValue{0};
    std::string strValue;
};

struct AsyncHttpRequest
{
    uint64_t requestId{0};
    int32_t playerId{-1};
    int32_t sessionToken{0};
    std::string httpMethod{"POST"};
    std::string endpoint{"/health"};
    std::string payloadCp1251;
    std::string pawnCallback;
    bool hasCustomArgs{false};
    std::vector<CallbackParam> customArgs;
};

struct AsyncHttpResponse
{
    uint64_t requestId{0};
    int32_t playerId{-1};
    int32_t sessionToken{0};
    int32_t httpStatus{200};
    std::string endpoint;
    std::string bodyCp1251;
    nlohmann::json parsedJson;
    std::string pawnCallback;
    bool hasCustomArgs{false};
    std::vector<CallbackParam> customArgs;
};

class HttpWorkerPool
{
public:
    static HttpWorkerPool &instance();

    void start(
        const std::string &baseUrl,
        const std::string &realmId,
        const std::string &bridgeSecret,
        size_t numThreads = 8,
        int64_t timeoutMs = 5000);

    void stop();

    bool isRunning() const { return running_.load(); }
    const std::string &realmId() const { return realmId_; }
    const std::string &baseUrl() const { return baseUrl_; }

    uint64_t enqueueRequest(AsyncHttpRequest &&req);

    AsyncHttpResponse performSyncRequest(
        const std::string &httpMethod,
        const std::string &endpoint,
        const std::string &payloadCp1251);

    std::vector<AsyncHttpResponse> drainCompletedResponses(size_t maxBatch = 64);

    size_t pendingCount();

private:
    struct WorkerLane
    {
        std::mutex mutex;
        std::condition_variable cv;
        std::queue<AsyncHttpRequest> queue;
        std::thread thread;
    };

    HttpWorkerPool() = default;
    ~HttpWorkerPool();

    void workerLoop(size_t laneIdx);
    AsyncHttpResponse performCurlRequest(const AsyncHttpRequest &req, void *reusableCurlHandle = nullptr);

    std::string baseUrl_{"http://sarp-nginx:80/api/v1"};
    std::string realmId_{"sa_main"};
    std::string bridgeSecret_{"sarp_bridge_shared_hmac_secret_2026"};
    int64_t timeoutMs_{5000};

    std::atomic<bool> running_{false};
    std::atomic<uint64_t> nextRequestId_{1};
    std::atomic<uint64_t> nextReadRobin_{0};
    std::atomic<size_t> inFlight_{0};

    std::vector<std::unique_ptr<WorkerLane>> lanes_;

    std::mutex respMutex_;
    std::queue<AsyncHttpResponse> respQueue_;
};

} // namespace sarp::bridge
