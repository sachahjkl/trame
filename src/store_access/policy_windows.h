#pragma once

#include <algorithm>
#include <condition_variable>
#include <cstdint>
#include <future>
#include <map>
#include <memory>
#include <mutex>
#include <string_view>
#include <thread>

namespace trame_store {
enum Status : int32_t {
    unavailable = 0, not_entitled = 1, unverified = 2, wrong_app = 3,
    entitled = 4, cancelled = 5, changed = 7, stopped = 8
};
using Reply = void (*)(void*, int32_t);

inline bool identifier(std::wstring_view id, size_t length) {
    return id.size() == length && std::all_of(id.begin(), id.end(), [](wchar_t c) {
        return (c >= L'0' && c <= L'9') || (c >= L'A' && c <= L'Z') ||
               (c >= L'a' && c <= L'z');
    });
}

inline bool matches(std::wstring_view sku, std::wstring_view product) {
    return identifier(product, 12) && sku.size() == 17 && sku.substr(0, 12) == product &&
           sku[12] == L'/' && identifier(sku.substr(13), 4);
}

template<class Licences>
Status rights(bool active, Licences const& licences, std::wstring_view product) {
    if (!active) return unverified;
    for (auto const& entry : licences) {
        if (!matches(entry.Key(), product)) continue;
        auto licence = entry.Value();
        if (licence.SkuStoreId() != entry.Key()) return unverified;
        if (licence.IsActive()) return entitled;
    }
    return not_entitled;
}

// Store events only wake the owner. It serializes callbacks and revokes before Stopped.
class Listener {
    std::mutex mutex;
    std::condition_variable wake;
    bool pending = false;
    bool closing = false;

public:
    void signal(bool stop = false) {
        std::lock_guard lock(mutex);
        closing |= stop;
        pending = true;
        wake.notify_one();
    }

    bool next() {
        std::unique_lock lock(mutex);
        wake.wait(lock, [&] { return pending; });
        pending = false;
        return !closing;
    }
};

class Watches {
    std::mutex mutex;
    std::map<uint64_t, std::shared_ptr<Listener>> listeners;
    uint64_t next_id = 1;

public:
    template<class Subscribe>
    uint64_t start(Subscribe subscribe, Reply reply, void* data) {
        auto listener = std::make_shared<Listener>();
        std::promise<bool> ready;
        auto registered = ready.get_future();
        uint64_t id;
        {
            std::lock_guard lock(mutex);
            if (!next_id) return 0;
            id = next_id++;
            listeners.emplace(id, listener);
        }
        try {
            std::thread([listener, subscribe, reply, data, ready = std::move(ready)]() mutable {
                bool active = false;
                try {
                    [[maybe_unused]] auto subscription = subscribe(listener);
                    active = true;
                    ready.set_value(true);
                    while (listener->next()) reply(data, changed);
                } catch (...) {
                    if (!active) {
                        ready.set_value(false);
                        return;
                    }
                }
                reply(data, stopped);
            }).detach();
            if (registered.get()) return id;
        } catch (...) {}
        stop(id);
        return 0;
    }

    void stop(uint64_t id) {
        std::lock_guard lock(mutex);
        auto it = listeners.find(id);
        if (it == listeners.end()) return;
        it->second->signal(true);
        listeners.erase(it);
    }
};
}
