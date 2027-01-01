#define NOMINMAX
#include <windows.h>
#include <appmodel.h>
#include <shobjidl.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Services.Store.h>
#include "policy_windows.h"

namespace {
using namespace trame_store;
using namespace winrt::Windows::Services::Store;

struct Apartment {
    Apartment() { winrt::init_apartment(); }
    ~Apartment() { winrt::uninit_apartment(); }
};

struct Identity {
    winrt::hstring family;
    winrt::hstring product;

    bool valid() const {
        return !family.empty() && std::wstring_view(family).find(L'\0') == std::wstring_view::npos &&
               identifier(product, 12);
    }

    bool installed() const {
        wchar_t name[PACKAGE_FAMILY_NAME_MAX_LENGTH + 1];
        UINT32 size = ARRAYSIZE(name);
        return GetCurrentPackageFamilyName(&size, name) == ERROR_SUCCESS && family == name;
    }
};

Identity identity(char const* family, intptr_t length, char const* product, intptr_t count) {
    if (!family || !product || length <= 0 || length > PACKAGE_FAMILY_NAME_MAX_LENGTH || count != 12)
        return {};
    return {winrt::to_hstring(std::string_view(family, static_cast<size_t>(length))),
            winrt::to_hstring(std::string_view(product, 12))};
}

Status snapshot(StoreContext const& store, Identity const& id) {
    if (!id.installed()) return wrong_app;
    auto app = store.GetAppLicenseAsync().get();
    if (!app) return unavailable;
    return rights(app.IsActive(), app.AddOnLicenses(), id.product);
}

Status read_current(Identity const& id) noexcept {
    try {
        if (!id.installed()) return wrong_app;
        Apartment apartment;
        return snapshot(StoreContext::GetDefault(), id);
    } catch (...) {
        return unavailable;
    }
}

Status purchase_result(StorePurchaseResult const& result, StoreContext const& store, Identity const& id) {
    HRESULT error = result.ExtendedError();
    if (error == HRESULT_FROM_WIN32(ERROR_CANCELLED) || error == E_ABORT) return cancelled;
    if (FAILED(error)) return unavailable;
    switch (result.Status()) {
    case StorePurchaseStatus::Succeeded:
    case StorePurchaseStatus::AlreadyPurchased:
        return snapshot(store, id);
    case StorePurchaseStatus::NotPurchased:
        return cancelled;
    default:
        return unavailable;
    }
}

// Allocate the coroutine before requesting a purchase. Only its synchronous part uses the HWND.
winrt::fire_and_forget buy(Identity id, HWND owner, Reply reply, void* data, bool& started) {
    bool requested = false;
    Status status = unavailable;
    try {
        auto store = StoreContext::GetDefault();
        winrt::check_hresult(store.as<::IInitializeWithWindow>()->Initialize(owner));
        auto operation = store.RequestPurchaseAsync(id.product);
        requested = true;
        started = true;
        co_await winrt::resume_background();
        auto result = co_await operation;
        status = purchase_result(result, store, id);
    } catch (winrt::hresult_canceled const&) {
        if (!requested) co_return;
        status = cancelled;
    } catch (...) {
        if (!requested) co_return;
    }
    reply(data, status);
}

struct Subscription {
    Apartment apartment;
    StoreContext store = StoreContext::GetDefault();
    winrt::event_token token;

    explicit Subscription(std::shared_ptr<Listener> const& listener)
        : token(store.OfflineLicensesChanged([listener](auto const&, auto const&) {
            listener->signal();
        })) {}
    ~Subscription() { store.OfflineLicensesChanged(token); }
};

Watches& watches() {
    static Watches registry;
    return registry;
}
}

extern "C" int32_t trame_store_access_read(char const* family, intptr_t length, char const* product,
                                          intptr_t count, Reply reply, void* data) noexcept {
    try {
        auto id = identity(family, length, product, count);
        if (!reply || !id.valid()) return 0;
        std::thread([id, reply, data] { reply(data, read_current(id)); }).detach();
        return 1;
    } catch (...) { return 0; }
}

extern "C" int32_t trame_store_access_purchase(char const* family, intptr_t length, char const* product,
                                              intptr_t count, HWND owner, Reply reply, void* data) noexcept {
    try {
        auto id = identity(family, length, product, count);
        if (!reply || !owner || !id.valid() || !id.installed()) return 0;
        if (GetWindowThreadProcessId(owner, nullptr) != GetCurrentThreadId()) return 0;
        APTTYPE type;
        APTTYPEQUALIFIER qualifier;
        if (FAILED(CoGetApartmentType(&type, &qualifier)) ||
            (type != APTTYPE_STA && type != APTTYPE_MAINSTA)) return 0;
        bool started = false;
        buy(id, owner, reply, data, started);
        return started;
    } catch (...) { return 0; }
}

extern "C" uint64_t trame_store_access_watch(char const* family, intptr_t length, char const* product,
                                            intptr_t count, Reply reply, void* data) noexcept {
    try {
        auto id = identity(family, length, product, count);
        if (!reply || !id.valid() || !id.installed()) return 0;
        return watches().start([](auto const& listener) { return Subscription(listener); }, reply, data);
    } catch (...) { return 0; }
}

extern "C" void trame_store_access_stop(uint64_t id) noexcept {
    watches().stop(id);
}
