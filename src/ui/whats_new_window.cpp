#include "whats_new_window.h"
#include "app_links.h"
#include "gdiplus_flat.h"
#include "theme_palette.h"
#include "../core/commercial_config.h"
#include "../core/i18n.h"
#include "../platform/theme_utils.h"

#include <shellapi.h>

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <string>

namespace vakit {

namespace {

constexpr wchar_t kWhatsNewClassName[] = L"PrayerBarWhatsNewWindow";

// Layout in DIPs (scaled by scale_).
constexpr int kDipW = 480;
constexpr int kPad = 24;
constexpr int kItemsY = 98;
constexpr int kItemH = 58;
constexpr int kItemCount = 5;
constexpr int kCardY = kItemsY + kItemCount * kItemH + 12;
constexpr int kSupportCardH = 136;
constexpr int kThanksCardH = 64;
constexpr int kFooterGap = 18;
constexpr int kFooterBtnH = 36;
constexpr int kBottomPad = 22;
constexpr int kAmountX = 92;
constexpr int kAmountW = 84;
constexpr int kAmountGap = 10;
constexpr int kAmountYInCard = 86;
constexpr int kAmountH = 34;

enum CtrlId : WORD {
    IDC_WN_FEEDBACK = 801,
    IDC_WN_OK = 802,
    IDC_WN_AMOUNT_0 = 810,  // 810..812
};

struct WnItem {
    StrId title;
    StrId body;
    const wchar_t* glyph;     // Segoe Fluent Icons
    const wchar_t* fallback;  // when the icon font is missing
    uint32_t color;
};

// This version's highlights. Update these (and the strings) for each release.
constexpr WnItem kItems[kItemCount] = {
    {StrId::WnItem1Title, StrId::WnItem1Body, L"\uE740", L"\u26F6", 0xFF0D9488u},
    {StrId::WnItem2Title, StrId::WnItem2Body, L"\uE767", L"\u266A", 0xFF16A34Au},
    {StrId::WnItem3Title, StrId::WnItem3Body, L"\uE707", L"\u2316", 0xFF2563EBu},
    {StrId::WnItem4Title, StrId::WnItem4Body, L"\uE787", L"\u25A6", 0xFFD97706u},
    {StrId::WnItem5Title, StrId::WnItem5Body, L"\uE7E8", L"\u23FB", 0xFF7C3AEDu},
};

struct CardColors {
    uint32_t fill;
    uint32_t border;
    uint32_t amountText;
};

CardColors GetCardColors(bool dark) {
    return dark ? CardColors{0xFF2A2118u, 0xFF5A4326u, 0xFFFDBA74u}
                : CardColors{0xFFFFF7EDu, 0xFFF5D0A9u, 0xFF9A3412u};
}

std::wstring GetControlString(HWND h) {
    int len = GetWindowTextLengthW(h);
    if (len <= 0) return {};
    std::wstring s(static_cast<size_t>(len) + 1, L'\0');
    GetWindowTextW(h, s.data(), len + 1);
    s.resize(static_cast<size_t>(len));
    return s;
}

// Double-buffered GDI+ drawing into hdc.
template <typename DrawFn>
void PaintBuffered(HDC hdc, int width, int height, DrawFn draw) {
    if (width <= 0 || height <= 0) return;
    gdip::EnsureInitialized();
    HDC memDc = CreateCompatibleDC(hdc);
    BITMAPINFO bmi{};
    bmi.bmiHeader.biSize = sizeof(BITMAPINFOHEADER);
    bmi.bmiHeader.biWidth = width;
    bmi.bmiHeader.biHeight = -height;
    bmi.bmiHeader.biPlanes = 1;
    bmi.bmiHeader.biBitCount = 32;
    bmi.bmiHeader.biCompression = BI_RGB;
    void* bits = nullptr;
    HBITMAP bmp = CreateDIBSection(hdc, &bmi, DIB_RGB_COLORS, &bits, nullptr, 0);
    if (!bmp || !bits) {
        if (bmp) DeleteObject(bmp);
        DeleteDC(memDc);
        return;
    }
    HGDIOBJ old = SelectObject(memDc, bmp);
    void* gBmp = nullptr;
    void* g = nullptr;
    if (gdip::GdipCreateBitmapFromScan0(width, height, width * 4, gdip::kPixelFormat32bppPARGB, bits, &gBmp) == 0 && gBmp) {
        if (gdip::GdipGetImageGraphicsContext(gBmp, &g) == 0 && g) {
            gdip::GdipSetSmoothingMode(g, gdip::kSmoothingModeAntiAlias);
            gdip::GdipSetTextRenderingHint(g, gdip::kTextRenderingHintAntiAlias);
            draw(g);
            gdip::GdipDeleteGraphics(g);
        }
        gdip::GdipDisposeImage(gBmp);
    }
    BitBlt(hdc, 0, 0, width, height, memDc, 0, 0, SRCCOPY);
    SelectObject(memDc, old);
    DeleteObject(bmp);
    DeleteDC(memDc);
}

void FillEllipseRotated(void* g, float cx, float cy, float w, float h, float angle, uint32_t argb) {
    void* brush = nullptr;
    if (gdip::GdipCreateSolidFill(argb, &brush) != 0 || !brush) return;
    gdip::GdipTranslateWorldTransform(g, cx, cy, gdip::kMatrixOrderPrepend);
    gdip::GdipRotateWorldTransform(g, angle, gdip::kMatrixOrderPrepend);
    gdip::GdipFillEllipse(g, brush, -w * 0.5f, -h * 0.5f, w, h);
    gdip::GdipResetWorldTransform(g);
    gdip::GdipDeleteBrush(brush);
}

// Two dates (hurma) drawn with ellipses, about `size` px square.
void DrawDates(void* g, float x, float y, float size) {
    struct Date { float cx, cy, angle; uint32_t body; };
    const Date dates[2] = {
        {x + size * 0.36f, y + size * 0.54f, -24.0f, 0xFF7B3F1Du},
        {x + size * 0.64f, y + size * 0.50f, 18.0f, 0xFF9A5530u},
    };
    const float w = size * 0.40f;
    const float h = size * 0.74f;
    for (const auto& d : dates) {
        FillEllipseRotated(g, d.cx, d.cy, w, h, d.angle, d.body);
        // Shine along one side.
        float rad = d.angle * 3.14159265f / 180.0f;
        float ox = -w * 0.18f * std::cos(rad);
        float oy = -w * 0.18f * std::sin(rad);
        FillEllipseRotated(g, d.cx + ox, d.cy + oy - h * 0.10f, w * 0.22f, h * 0.46f, d.angle, 0x55FFFFFFu);
        // Stem cap at the top.
        float sx = d.cx + std::sin(rad) * h * 0.47f;
        float sy = d.cy - std::cos(rad) * h * 0.47f;
        FillEllipseRotated(g, sx, sy, w * 0.34f, w * 0.20f, d.angle, 0xFF5B6B2Eu);
    }
}

} // namespace

WhatsNewWindow::WhatsNewWindow(SettingsStore& settingsStore, LicenseManager& licenseManager)
    : settingsStore_(settingsStore), licenseManager_(licenseManager) {
    HINSTANCE hInst = GetModuleHandleW(nullptr);
    WNDCLASSEXW wc{};
    wc.cbSize = sizeof(wc);
    wc.lpfnWndProc = WndProcStatic;
    wc.hInstance = hInst;
    wc.hIcon = LoadIconW(hInst, MAKEINTRESOURCEW(101));
    wc.hCursor = LoadCursorW(nullptr, IDC_ARROW);
    wc.lpszClassName = kWhatsNewClassName;
    RegisterClassExW(&wc);
}

WhatsNewWindow::~WhatsNewWindow() {
    CloseNow();
    if (uiFont_) DeleteObject(uiFont_);
}

bool WhatsNewWindow::ShowsSupportCard() const {
    return tier_ != LicenseTier::ProAnnual && tier_ != LicenseTier::ProLifetime;
}

int WhatsNewWindow::ClientHeightDip() const {
    int cardH = ShowsSupportCard() ? kSupportCardH : kThanksCardH;
    return kCardY + cardH + kFooterGap + kFooterBtnH + kBottomPad;
}

void WhatsNewWindow::OpenOrFocus() {
    settings_ = settingsStore_.Load();
    tier_ = licenseManager_.GetStatus().tier;

    if (hwnd_) {
        if (IsIconic(hwnd_)) ShowWindow(hwnd_, SW_RESTORE);
        ShowWindow(hwnd_, SW_SHOW);
        SetForegroundWindow(hwnd_);
        InvalidateRect(hwnd_, nullptr, FALSE);
        return;
    }

    isDark_ = !IsAppLight(settings_.themeMode);
    ApplyWin11AppDarkMode(settings_.themeMode);

    POINT pt{};
    GetCursorPos(&pt);
    HMONITOR mon = MonitorFromPoint(pt, MONITOR_DEFAULTTOPRIMARY);
    MONITORINFO mi{};
    mi.cbSize = sizeof(mi);
    GetMonitorInfoW(mon, &mi);
    int workW = mi.rcWork.right - mi.rcWork.left;
    int workH = mi.rcWork.bottom - mi.rcWork.top;

    UINT dpi = GetDpiForMonitorCompat(mon);
    scale_ = dpi >= 96 ? static_cast<double>(dpi) / 96.0 : 1.0;
    // Shrink on short screens so the whole sheet stays visible.
    double fit = (workH * 0.90) / (ClientHeightDip() + 40.0);
    scale_ = std::max(0.75, std::min(scale_, fit));

    const DWORD style = WS_OVERLAPPED | WS_CAPTION | WS_SYSMENU | WS_CLIPCHILDREN;
    RECT rc{0, 0, static_cast<LONG>(std::llround(kDipW * scale_)), static_cast<LONG>(std::llround(ClientHeightDip() * scale_))};
    AdjustWindowRectEx(&rc, style, FALSE, 0);
    int winW = rc.right - rc.left;
    int winH = rc.bottom - rc.top;
    int x = mi.rcWork.left + (workW - winW) / 2;
    int y = mi.rcWork.top + std::max(0, (workH - winH) / 2);

    hwnd_ = CreateWindowExW(0, kWhatsNewClassName, Tr(settings_.language, StrId::WnWindowTitle), style,
                            x, y, winW, winH, nullptr, nullptr, GetModuleHandleW(nullptr), this);
    if (!hwnd_) return;

    ApplyWindowDwmStyle(hwnd_, isDark_, 2, 2);
    if (uiFont_) DeleteObject(uiFont_);
    uiFont_ = CreateWin11Font(-static_cast<int>(std::llround(13.0 * scale_)), FW_NORMAL, false);
    CreateControls();

    ShowWindow(hwnd_, SW_SHOW);
    SetForegroundWindow(hwnd_);
    if (okBtn_) SetFocus(okBtn_);
}

void WhatsNewWindow::CloseNow() {
    if (!hwnd_) return;
    HWND h = hwnd_;
    hwnd_ = nullptr;
    feedbackBtn_ = nullptr;
    okBtn_ = nullptr;
    for (auto& b : amountBtns_) b = nullptr;
    DestroyWindow(h);
    if (settings_.autoOptimizeMemory) TrimWorkingSet();
}

void WhatsNewWindow::CreateControls() {
    auto S = [&](int v) -> int { return static_cast<int>(std::llround(v * scale_)); };
    HINSTANCE hInst = GetModuleHandleW(nullptr);
    AppLanguage lang = settings_.language;

    auto mkBtn = [&](WORD id, int x, int y, int w, int h, const wchar_t* txt) -> HWND {
        HWND c = CreateWindowExW(0, L"BUTTON", txt, WS_CHILD | WS_VISIBLE | WS_TABSTOP | BS_OWNERDRAW,
                                 S(x), S(y), S(w), S(h), hwnd_,
                                 reinterpret_cast<HMENU>(static_cast<UINT_PTR>(id)), hInst, nullptr);
        SendMessageW(c, WM_SETFONT, reinterpret_cast<WPARAM>(uiFont_), TRUE);
        return c;
    };

    if (ShowsSupportCard()) {
        DonateCurrency cur = DetectDonateCurrency(ResolveEffectiveLanguage(lang));
        for (int i = 0; i < 3; ++i) {
            amountBtns_[i] = mkBtn(static_cast<WORD>(IDC_WN_AMOUNT_0 + i),
                                   kAmountX + i * (kAmountW + kAmountGap), kCardY + kAmountYInCard,
                                   kAmountW, kAmountH, DonateAmountLabel(cur, i));
        }
    }

    int footerY = ClientHeightDip() - kBottomPad - kFooterBtnH;
    feedbackBtn_ = mkBtn(IDC_WN_FEEDBACK, kPad, footerY, 210, kFooterBtnH, Tr(lang, StrId::WnFeedbackBtn));
    okBtn_ = mkBtn(IDC_WN_OK, kDipW - kPad - 130, footerY, 130, kFooterBtnH, Tr(lang, StrId::BtnOk));
}

void WhatsNewWindow::PaintCanvas(HDC hdc, int width, int height) {
    PaintBuffered(hdc, width, height, [&](void* g) {
        auto pal = theme::GetUiPalette(isDark_, settings_.useSystemAccentColor);
        AppLanguage lang = settings_.language;
        const float s = static_cast<float>(scale_);
        const float pad = kPad * s;
        const float cw = static_cast<float>(width) - pad * 2.0f;

        gdip::GdipGraphicsClear(g, pal.bgWindow);
        void* uiFam = gdip::CreateBestUiFontFamily(false);
        void* dispFam = gdip::CreateBestUiFontFamily(true);
        void* iconFam = gdip::CreateFluentIconFontFamily();

        // Header
        theme::DrawBrandLogoTile(g, pad, 22.0f * s, 40.0f * s);
        gdip::DrawTextBox(g, Tr(lang, StrId::WnHeading), dispFam, 19.0f * s, true, pal.textPrimary,
                          76.0f * s, 19.0f * s, cw - 52.0f * s, 26.0f * s,
                          gdip::kStringAlignmentNear, gdip::kStringAlignmentCenter);
        wchar_t sub[160];
        swprintf_s(sub, Tr(lang, StrId::WnSubheadingFmt), commercial::kAppVersionW);
        gdip::DrawTextBox(g, sub, uiFam, 12.0f * s, false, pal.textSecondary,
                          76.0f * s, 45.0f * s, cw - 52.0f * s, 20.0f * s,
                          gdip::kStringAlignmentNear, gdip::kStringAlignmentCenter);
        void* divider = nullptr;
        if (gdip::GdipCreatePen1(pal.borderSubtle, std::max(1.0f, s), gdip::kUnitPixel, &divider) == 0 && divider) {
            gdip::GdipDrawLine(g, divider, pad, 82.0f * s, pad + cw, 82.0f * s);
            gdip::GdipDeletePen(divider);
        }

        // Highlights
        for (int i = 0; i < kItemCount; ++i) {
            const WnItem& it = kItems[i];
            float y = (kItemsY + i * kItemH) * s;
            uint32_t col = it.color;
            if (isDark_) col = (col & 0xFF000000u) | ((col & 0x00FEFEFEu) >> 1) | 0x00404040u;  // lift for dark
            gdip::FillRoundedRect(g, pad, y + 2.0f * s, 36.0f * s, 36.0f * s, 9.0f * s, theme::WithAlpha(isDark_ ? 0x38u : 0x1Fu, col));
            gdip::DrawFluentIcon(g, iconFam, it.glyph, uiFam, it.fallback, 16.0f * s, col,
                                 pad, y + 2.0f * s, 36.0f * s, 36.0f * s);
            gdip::DrawTextBox(g, Tr(lang, it.title), uiFam, 13.0f * s, true, pal.textPrimary,
                              74.0f * s, y, cw - 50.0f * s, 20.0f * s,
                              gdip::kStringAlignmentNear, gdip::kStringAlignmentCenter);
            gdip::DrawTextBoxWrap(g, Tr(lang, it.body), uiFam, 11.3f * s, false, pal.textSecondary,
                                  74.0f * s, y + 20.0f * s, cw - 50.0f * s, 34.0f * s,
                                  gdip::kStringAlignmentNear, gdip::kStringAlignmentNear);
        }

        // Support ("buy me a date") card, or a thank-you note for Pro
        float cardY = kCardY * s;
        if (ShowsSupportCard()) {
            CardColors cc = GetCardColors(isDark_);
            float cardH = kSupportCardH * s;
            gdip::FillRoundedRect(g, pad, cardY, cw, cardH, 12.0f * s, cc.fill);
            gdip::StrokeRoundedRect(g, pad, cardY, cw, cardH, 12.0f * s, cc.border, 1.0f);
            DrawDates(g, pad + 14.0f * s, cardY + 16.0f * s, 44.0f * s);
            gdip::DrawTextBox(g, Tr(lang, StrId::WnSupportTitle), dispFam, 14.5f * s, true, pal.textPrimary,
                              kAmountX * s, cardY + 12.0f * s, cw - (kAmountX - kPad + 14) * s, 24.0f * s,
                              gdip::kStringAlignmentNear, gdip::kStringAlignmentCenter);
            gdip::DrawTextBoxWrap(g, Tr(lang, StrId::WnSupportBody), uiFam, 11.2f * s, false, pal.textSecondary,
                                  kAmountX * s, cardY + 38.0f * s, cw - (kAmountX - kPad + 14) * s, 40.0f * s,
                                  gdip::kStringAlignmentNear, gdip::kStringAlignmentNear);
        } else {
            float cardH = kThanksCardH * s;
            gdip::FillRoundedRect(g, pad, cardY, cw, cardH, 12.0f * s, pal.bgHighlight);
            gdip::StrokeRoundedRect(g, pad, cardY, cw, cardH, 12.0f * s, pal.borderAccentSoft, 1.0f);
            gdip::DrawFluentIcon(g, iconFam, L"\uEB52", uiFam, L"\u2665", 18.0f * s, isDark_ ? 0xFFF472B6u : 0xFFDB2777u,
                                 pad + 12.0f * s, cardY, 36.0f * s, cardH);
            gdip::DrawTextBoxWrap(g, Tr(lang, StrId::WnProThanks), uiFam, 11.8f * s, false, pal.textPrimary,
                                  pad + 56.0f * s, cardY + 6.0f * s, cw - 70.0f * s, cardH - 12.0f * s,
                                  gdip::kStringAlignmentNear, gdip::kStringAlignmentCenter);
        }

        if (iconFam) gdip::GdipDeleteFontFamily(iconFam);
        if (dispFam) gdip::GdipDeleteFontFamily(dispFam);
        if (uiFam) gdip::GdipDeleteFontFamily(uiFam);
    });
}

void WhatsNewWindow::PaintButton(DRAWITEMSTRUCT* dis) {
    int w = dis->rcItem.right - dis->rcItem.left;
    int h = dis->rcItem.bottom - dis->rcItem.top;
    WORD id = static_cast<WORD>(dis->CtlID);
    bool pressed = (dis->itemState & ODS_SELECTED) != 0;
    bool focused = (dis->itemState & ODS_FOCUS) != 0;
    bool isAmount = id >= IDC_WN_AMOUNT_0 && id < IDC_WN_AMOUNT_0 + 3;
    bool isOk = id == IDC_WN_OK;
    std::wstring label = GetControlString(dis->hwndItem);

    PaintBuffered(dis->hDC, w, h, [&](void* g) {
        auto pal = theme::GetUiPalette(isDark_, settings_.useSystemAccentColor);
        CardColors cc = GetCardColors(isDark_);
        const float s = static_cast<float>(scale_);
        gdip::GdipGraphicsClear(g, isAmount ? cc.fill : pal.bgWindow);

        uint32_t fill = pal.bgBtn;
        uint32_t border = pal.border;
        uint32_t fg = pal.textPrimary;
        bool bold = false;
        if (isOk) {
            fill = pressed ? theme::WithAlpha(0xCCu, pal.accent) : pal.accent;
            border = pal.accent;
            fg = pal.accentTextOnFill;
            bold = true;
        } else if (isAmount) {
            fill = pressed ? cc.border : (isDark_ ? 0xFF33281Cu : 0xFFFFFFFFu);
            border = theme::WithAlpha(0x99u, cc.amountText);
            fg = cc.amountText;
            bold = true;
        } else if (pressed) {
            fill = pal.bgBtnPressed;
        }
        if (focused && !isOk) border = pal.accent;

        float r = (isAmount ? 8.0f : 6.0f) * s;
        gdip::FillRoundedRect(g, 0.5f, 0.5f, w - 1.0f, h - 1.0f, r, fill);
        gdip::StrokeRoundedRect(g, 0.5f, 0.5f, w - 1.0f, h - 1.0f, r, border, focused && isOk ? 2.0f : 1.0f);

        void* fam = gdip::CreateBestUiFontFamily(false);
        if (id == IDC_WN_FEEDBACK) {
            void* iconFam = gdip::CreateFluentIconFontFamily();
            gdip::DrawFluentIcon(g, iconFam, L"\uED15", fam, L"\u2709", 13.0f * s, pal.accent,
                                 10.0f * s, 0.0f, 22.0f * s, static_cast<float>(h));
            if (iconFam) gdip::GdipDeleteFontFamily(iconFam);
            gdip::DrawTextBox(g, label, fam, 11.6f * s, false, fg, 36.0f * s, 0.0f, w - 44.0f * s, static_cast<float>(h),
                              gdip::kStringAlignmentNear, gdip::kStringAlignmentCenter);
        } else {
            gdip::DrawTextBox(g, label, fam, (isAmount ? 12.4f : 11.8f) * s, bold, fg, 4.0f * s, 0.0f, w - 8.0f * s,
                              static_cast<float>(h), gdip::kStringAlignmentCenter, gdip::kStringAlignmentCenter);
        }
        if (fam) gdip::GdipDeleteFontFamily(fam);
    });
}

LRESULT CALLBACK WhatsNewWindow::WndProcStatic(HWND hWnd, UINT msg, WPARAM wParam, LPARAM lParam) {
    WhatsNewWindow* self = nullptr;
    if (msg == WM_NCCREATE) {
        auto* cs = reinterpret_cast<CREATESTRUCTW*>(lParam);
        self = static_cast<WhatsNewWindow*>(cs->lpCreateParams);
        SetWindowLongPtrW(hWnd, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(self));
    } else {
        self = reinterpret_cast<WhatsNewWindow*>(GetWindowLongPtrW(hWnd, GWLP_USERDATA));
    }
    return self ? self->WndProc(hWnd, msg, wParam, lParam) : DefWindowProcW(hWnd, msg, wParam, lParam);
}

LRESULT WhatsNewWindow::WndProc(HWND hWnd, UINT msg, WPARAM wParam, LPARAM lParam) {
    switch (msg) {
        case WM_ERASEBKGND:
            return 1;

        case WM_PAINT: {
            PAINTSTRUCT ps{};
            HDC hdc = BeginPaint(hWnd, &ps);
            RECT rc{};
            GetClientRect(hWnd, &rc);
            PaintCanvas(hdc, rc.right - rc.left, rc.bottom - rc.top);
            EndPaint(hWnd, &ps);
            return 0;
        }

        case WM_DRAWITEM: {
            auto* dis = reinterpret_cast<DRAWITEMSTRUCT*>(lParam);
            if (!dis) break;
            PaintButton(dis);
            return TRUE;
        }

        case WM_COMMAND: {
            WORD id = LOWORD(wParam);
            if (HIWORD(wParam) != BN_CLICKED) break;
            AppLanguage eff = ResolveEffectiveLanguage(settings_.language);
            if (id == IDC_WN_FEEDBACK) {
                std::wstring url = FeedbackFormUrl(eff);
                ShellExecuteW(hWnd, L"open", url.c_str(), nullptr, nullptr, SW_SHOWNORMAL);
            } else if (id >= IDC_WN_AMOUNT_0 && id < IDC_WN_AMOUNT_0 + 3) {
                ShellExecuteW(hWnd, L"open", DonateAmountUri(DetectDonateCurrency(eff), id - IDC_WN_AMOUNT_0),
                              nullptr, nullptr, SW_SHOWNORMAL);
            } else if (id == IDC_WN_OK || id == IDCANCEL) {
                CloseNow();
            }
            return 0;
        }

        case WM_CLOSE:
            CloseNow();
            return 0;

        case WM_DESTROY:
            hwnd_ = nullptr;
            return 0;
    }
    return DefWindowProcW(hWnd, msg, wParam, lParam);
}

} // namespace vakit
