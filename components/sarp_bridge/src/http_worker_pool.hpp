#pragma once

#include <atomic>
#include <condition_variable>
#include <cstdint>
#include <functional>
#include <mutex>
#include <queue>
#include <string>
#include <thread>
#include <vector>

namespace sarp::bridge
{

struct AsyncHttpRequest
{
    uint64_t requestId{0};
    int32_t playerId{-1};
    int32_t sessionToken{0};
    std::string httpMethod{"POST"};
    std::string endpoint{"/health"};
    std::string payloadCp1251;
    std::string pawnCallback{"OnEngineBridgeResponse"};
};

struct AsyncHttpResponse
{
    uint64_t requestId{0};
    int32_t playerId{-1};
    int32_t sessionToken{0};
    int32_t httpStatus{200};
    std::string endpoint;
    std::string bodyCp1251;
    std::string pawnCallback;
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

    uint64_t enqueueRequest(
        int32_t playerId,
        int32_t sessionToken,
        const std::string &httpMethod,
        const std::string &endpoint,
        const std::string &payloadCp1251,
        const std::string &pawnCallback);

    std::vector<AsyncHttpResponse> drainCompletedResponses(size_t maxBatch = 32);

private:
    HttpWorkerPool() = default;
    ~HttpWorkerPool();

    void workerLoop();
    AsyncHttpResponse performCurlRequest(const AsyncHttpRequest &req);

    std::string baseUrl_{"http://sarp-nginx:80/api/v1"};
    std::string realmId_{"sa_main"};
    std::string bridgeSecret_{"sarp_bridge_shared_hmac_secret_2026"};
    int64_t timeoutMs_{5000};

    std::atomic<bool> running_{false};
    std::atomic<uint64_t> nextRequestId_{1};

    std::mutex reqMutex_;
    std::condition_variable reqCv_;
    std::queue<AsyncHttpRequest> reqQueue_;

    std::mutex respMutex_;
    std::queue<AsyncHttpResponse> respQueue_;

    std::vector<std::thread> workers_;
};

} // namespace sarp::bridge
