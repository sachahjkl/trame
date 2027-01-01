#include "../../src/store_access/policy_windows.h"
#include <cassert>
#include <chrono>
#include <vector>

using namespace trame_store;
using namespace std::chrono_literals;

struct Entry {
    std::wstring_view key, sku;
    bool active;
    auto Key() const { return key; }
    auto Value() const { return *this; }
    auto SkuStoreId() const { return sku; }
    bool IsActive() const { return active; }
};

struct Trace {
    Watches* watches;
    uint64_t id = 0;
    std::promise<void> done;
    std::vector<int32_t> events;
    bool revoked = false;

    static void receive(void* data, int32_t event) {
        auto& self = *static_cast<Trace*>(data);
        self.events.push_back(event);
        if (event == changed) {
            self.watches->stop(self.id);
            self.watches->stop(self.id);
        } else {
            assert(event == stopped && self.revoked);
            self.done.set_value_at_thread_exit();
        }
    }
};

struct Subscription {
    Trace* trace;
    ~Subscription() { trace->revoked = true; }
};

int main() {
    constexpr auto product = L"9NBLGGH4R315";
    constexpr auto sku = L"9NBLGGH4R315/000N";
    assert(!matches(L"9NBLGGH4R315X/000N", product));
    assert(!matches(L"9NBLGGH4R315/000N/4KW6QZD2VN6X", product));
    assert(!matches(L"9NBLGGH4R315/000!", product));
    std::vector<Entry> licences{{sku, sku, true}};
    assert(rights(true, licences, product) == entitled);
    assert(rights(false, licences, product) == unverified);
    assert(rights(true, licences, L"9NBLGGH4R316") == not_entitled);
    licences[0].active = false;
    assert(rights(true, licences, product) == not_entitled);
    licences[0].sku = L"9NBLGGH4R316/000N";
    assert(rights(true, licences, product) == unverified);
    licences.clear();
    assert(rights(true, licences, product) == not_entitled);

    Watches watches;
    Trace first{}, second{};
    first.watches = second.watches = &watches;
    auto failed = watches.start([](auto) -> Subscription { throw 1; }, Trace::receive, nullptr);
    assert(!failed);
    std::shared_ptr<Listener> source;
    first.id = watches.start([&](auto listener) {
        source = listener;
        return Subscription{&first};
    }, Trace::receive, &first);
    second.id = watches.start([&](auto) { return Subscription{&second}; }, Trace::receive, &second);
    assert(first.id && second.id && first.id != second.id);
    auto a = first.done.get_future();
    auto b = second.done.get_future();
    source->signal();
    watches.stop(second.id);
    watches.stop(second.id);
    assert(a.wait_for(5s) == std::future_status::ready);
    assert(b.wait_for(5s) == std::future_status::ready);
    source->signal();
    watches.stop(first.id);
    assert((first.events == std::vector<int32_t>{changed, stopped}));
    assert((second.events == std::vector<int32_t>{stopped}));
}
