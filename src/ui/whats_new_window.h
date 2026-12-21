#pragma once

#include "../core/license_manager.h"
#include "../core/models.h"
#include "../core/settings_store.h"

#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>

namespace vakit {

// "What's new" screen shown once after an update: this version's changes, the
// "buy me a date" support card (hidden for Pro) and a feedback button.
class WhatsNewWindow {
public:
    WhatsNewWindow(SettingsStore& settingsStore, LicenseManager& licenseManager);
    ~WhatsNewWindow();

    void OpenOrFocus();
    void CloseNow();
    bool IsOpen() const { return hwnd_ != nullptr; }

private:
    static LRESULT CALLBACK WndProcStatic(HWND hWnd, UINT msg, WPARAM wParam, LPARAM lParam);
    LRESULT WndProc(HWND hWnd, UINT msg, WPARAM wParam, LPARAM lParam);

    void CreateControls();
    void PaintCanvas(HDC hdc, int width, int height);
    void PaintButton(DRAWITEMSTRUCT* dis);
    bool ShowsSupportCard() const;
    int ClientHeightDip() const;

    SettingsStore& settingsStore_;
    LicenseManager& licenseManager_;
    AppSettings settings_{};
    LicenseTier tier_ = LicenseTier::Free;

    HWND hwnd_ = nullptr;
    HWND feedbackBtn_ = nullptr;
    HWND okBtn_ = nullptr;
    HWND amountBtns_[3]{};
    HFONT uiFont_ = nullptr;
    bool isDark_ = false;
    double scale_ = 1.0;
};

} // namespace vakit
