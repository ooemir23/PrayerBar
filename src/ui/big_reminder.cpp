#include "big_reminder.h"
#include "gdiplus_flat.h"
#include "theme_palette.h"
#include "../core/i18n.h"
#include "../core/schedule_service.h"
#include "../platform/theme_utils.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <string>

namespace vakit {

namespace {

constexpr wchar_t kBigReminderClassName[] = L"PrayerBarBigReminder";
constexpr UINT_PTR kTickTimerId = 1;
constexpr int kEscHotkeyId = 0xB0A1;

// Card layout in DIPs.
constexpr float kCardW = 480.0f;
constexpr float kCardH = 556.0f;
constexpr float kRingTop = 84.0f;
constexpr float kRingD = 240.0f;
constexpr float kRingStroke = 10.0f;

constexpr uint32_t kTextMain = 0xFFF5F5F5u;
constexpr uint32_t kTextSoft = 0xB8FFFFFFu;
constexpr uint32_t kTextMuted = 0x80FFFFFFu;

// Separable box blur on 32-bit BGRX pixels, `passes` times (3 passes ≈ Gaussian).
void BoxBlur(uint32_t* px, int w, int h, int radius, int passes) {
    if (w <= 0 || h <= 0 || radius <= 0) return;
    std::vector<uint32_t> tmp(static_cast<size_t>(w) * h);
    auto blurLine = [&](const uint32_t* src, uint32_t* dst, int n, int stride) {
        int sum[3] = {0, 0, 0};
        auto at = [&](int i) { return src[static_cast<size_t>(std::clamp(i, 0, n - 1)) * stride]; };
        for (int i = -radius; i <= radius; ++i) {
            uint32_t c = at(i);
            sum[0] += c & 0xFF; sum[1] += (c >> 8) & 0xFF; sum[2] += (c >> 16) & 0xFF;
        }
        const int div = radius * 2 + 1;
        for (int i = 0; i < n; ++i) {
            dst[static_cast<size_t>(i) * stride] = static_cast<uint32_t>(sum[0] / div) |
                                                   (static_cast<uint32_t>(sum[1] / div) << 8) |
                                                   (static_cast<uint32_t>(sum[2] / div) << 16) | 0xFF000000u;
            uint32_t out = at(i - radius);
            uint32_t in = at(i + radius + 1);
            sum[0] += static_cast<int>(in & 0xFF) - static_cast<int>(out & 0xFF);
            sum[1] += static_cast<int>((in >> 8) & 0xFF) - static_cast<int>((out >> 8) & 0xFF);
            sum[2] += static_cast<int>((in >> 16) & 0xFF) - static_cast<int>((out >> 16) & 0xFF);
        }
    };
    for (int p = 0; p < passes; ++p) {
        for (int y = 0; y < h; ++y) blurLine(px + static_cast<size_t>(y) * w, tmp.data() + static_cast<size_t>(y) * w, w, 1);
        for (int x = 0; x < w; ++x) blurLine(tmp.data() + x, px + x, h, w);
    }
}

HBITMAP CreateDib32(HDC ref, int w, int h, void** bits) {
    BITMAPINFO bmi{};
    bmi.bmiHeader.biSize = sizeof(BITMAPINFOHEADER);
    bmi.bmiHeader.biWidth = w;
    bmi.bmiHeader.biHeight = -h;
    bmi.bmiHeader.biPlanes = 1;
    bmi.bmiHeader.biBitCount = 32;
    bmi.bmiHeader.biCompression = BI_RGB;
    return CreateDIBSection(ref, &bmi, DIB_RGB_COLORS, bits, nullptr, 0);
}

// Frosted copy of the screen area `r`: shrink, blur, darken, warm with the prayer color, scale back up.
bool BuildFrostedBackground(const RECT& r, uint32_t accent, HDC& outDc, HBITMAP& outBmp, HGDIOBJ& outOld) {
    const int w = r.right - r.left;
    const int h = r.bottom - r.top;
    if (w <= 0 || h <= 0) return false;
    constexpr int kDown = 12;
    const int sw = std::max(8, w / kDown);
    const int sh = std::max(8, h / kDown);

    HDC screen = GetDC(nullptr);
    void* sBits = nullptr;
    HBITMAP sBmp = CreateDib32(screen, sw, sh, &sBits);
    HDC sDc = CreateCompatibleDC(screen);
    HGDIOBJ sOld = sBmp ? SelectObject(sDc, sBmp) : nullptr;
    if (sBmp && sBits) {
        SetStretchBltMode(sDc, HALFTONE);
        SetBrushOrgEx(sDc, 0, 0, nullptr);
        StretchBlt(sDc, 0, 0, sw, sh, screen, r.left, r.top, w, h, SRCCOPY | CAPTUREBLT);
        GdiFlush();
        auto* px = static_cast<uint32_t*>(sBits);
        BoxBlur(px, sw, sh, 3, 3);
        const int ar = (accent >> 16) & 0xFF, ag = (accent >> 8) & 0xFF, ab = accent & 0xFF;
        for (int i = 0; i < sw * sh; ++i) {
            uint32_t c = px[i];
            int b = c & 0xFF, g = (c >> 8) & 0xFF, rr = (c >> 16) & 0xFF;
            // Dark frosted layer with a faint tint of the prayer color; dark enough that the
            // white text stays readable even over a white window.
            rr = rr * 26 / 100 + ar * 6 / 100 + 6;
            g = g * 26 / 100 + ag * 6 / 100 + 6;
            b = b * 26 / 100 + ab * 6 / 100 + 6;
            px[i] = static_cast<uint32_t>(std::min(b, 255)) | (static_cast<uint32_t>(std::min(g, 255)) << 8) |
                    (static_cast<uint32_t>(std::min(rr, 255)) << 16) | 0xFF000000u;
        }
    }

    void* bBits = nullptr;
    HBITMAP bBmp = CreateDib32(screen, w, h, &bBits);
    HDC bDc = CreateCompatibleDC(screen);
    HGDIOBJ bOld = bBmp ? SelectObject(bDc, bBmp) : nullptr;
    bool ok = false;
    if (bBmp && bBits) {
        std::memset(bBits, 0, static_cast<size_t>(w) * h * 4);
        gdip::EnsureInitialized();
        void* bigImg = nullptr;
        void* g = nullptr;
        if (gdip::GdipCreateBitmapFromScan0(w, h, w * 4, gdip::kPixelFormat32bppRGB, bBits, &bigImg) == 0 && bigImg &&
            gdip::GdipGetImageGraphicsContext(bigImg, &g) == 0 && g) {
            gdip::GdipSetSmoothingMode(g, gdip::kSmoothingModeAntiAlias);
            gdip::GdipSetInterpolationMode(g, gdip::kInterpolationModeHighQualityBilinear);
            void* smallImg = nullptr;
            if (sBits && gdip::GdipCreateBitmapFromScan0(sw, sh, sw * 4, gdip::kPixelFormat32bppRGB, sBits, &smallImg) == 0 && smallImg) {
                // Overscan so the soft image edges fall outside the screen.
                gdip::GdipDrawImageRectI(g, smallImg, -kDown * 2, -kDown * 2, w + kDown * 4, h + kDown * 4);
                gdip::GdipDisposeImage(smallImg);
            }
            // Soft glow of the prayer color behind the card.
            float rad = static_cast<float>(std::min(w, h)) * 0.62f;
            void* path = nullptr;
            if (gdip::GdipCreatePath(gdip::kFillModeAlternate, &path) == 0 && path) {
                gdip::GdipAddPathEllipse(path, w * 0.5f - rad, h * 0.5f - rad, rad * 2.0f, rad * 2.0f);
                void* brush = nullptr;
                if (gdip::GdipCreatePathGradientFromPath(path, &brush) == 0 && brush) {
                    gdip::GdipSetPathGradientCenterColor(brush, theme::WithAlpha(0x46u, accent));
                    uint32_t surround = theme::WithAlpha(0x00u, accent);
                    int count = 1;
                    gdip::GdipSetPathGradientSurroundColorsWithCount(brush, &surround, &count);
                    gdip::GdipFillPath(g, brush, path);
                    gdip::GdipDeleteBrush(brush);
                }
                gdip::GdipDeletePath(path);
            }
            gdip::GdipDeleteGraphics(g);
            ok = true;
        }
        if (bigImg) gdip::GdipDisposeImage(bigImg);
    }

    if (sOld) SelectObject(sDc, sOld);
    DeleteDC(sDc);
    if (sBmp) DeleteObject(sBmp);
    ReleaseDC(nullptr, screen);

    if (!ok) {
        if (bOld) SelectObject(bDc, bOld);
        DeleteDC(bDc);
        if (bBmp) DeleteObject(bBmp);
        return false;
    }
    outDc = bDc;
    outBmp = bBmp;
    outOld = bOld;
    return true;
}

void* CreateLightFontFamily() {
    void* family = nullptr;
    if (gdip::GdipCreateFontFamilyFromName(L"Segoe UI Light", nullptr, &family) == 0 && family) return family;
    if (gdip::GdipCreateFontFamilyFromName(L"Segoe UI Semilight", nullptr, &family) == 0 && family) return family;
    return gdip::CreateBestUiFontFamily(false);
}

float MeasureTextWidth(void* g, const std::wstring& text, void* family, float px, bool bold) {
    if (!g || !family || text.empty()) return 0.0f;
    void* font = nullptr;
    void* fmt = nullptr;
    float width = 0.0f;
    gdip::GdipCreateFont(family, px, bold ? gdip::kFontStyleBold : gdip::kFontStyleRegular, gdip::kUnitPixel, &font);
    gdip::GdipStringFormatGetGenericTypographic(&fmt);
    if (font && fmt) {
        gdip::RectF layout{0.0f, 0.0f, 10000.0f, 1000.0f};
        gdip::RectF box{};
        if (gdip::GdipMeasureString(g, text.c_str(), static_cast<int>(text.size()), font, &layout, fmt, &box, nullptr, nullptr) == 0) {
            width = box.width;
        }
    }
    if (fmt) gdip::GdipDeleteStringFormat(fmt);
    if (font) gdip::GdipDeleteFont(font);
    return width;
}

bool IsNightPrayer(PrayerKind k) {
    return k == PrayerKind::Imsak || k == PrayerKind::Aksam || k == PrayerKind::Yatsi;
}

std::wstring FormatCountdown(int64_t sec) {
    if (sec < 0) sec = 0;
    wchar_t buf[32];
    if (sec >= 3600) {
        swprintf_s(buf, L"%lld:%02lld:%02lld", static_cast<long long>(sec / 3600),
                   static_cast<long long>((sec / 60) % 60), static_cast<long long>(sec % 60));
    } else {
        swprintf_s(buf, L"%02lld:%02lld", static_cast<long long>(sec / 60), static_cast<long long>(sec % 60));
    }
    return buf;
}

BOOL CALLBACK CollectMonitors(HMONITOR mon, HDC, LPRECT, LPARAM data) {
    reinterpret_cast<std::vector<HMONITOR>*>(data)->push_back(mon);
    return TRUE;
}

} // namespace

BigReminderOverlay::BigReminderOverlay() {
    WNDCLASSEXW wc{};
    wc.cbSize = sizeof(wc);
    wc.lpfnWndProc = WndProcStatic;
    wc.hInstance = GetModuleHandleW(nullptr);
    wc.hCursor = LoadCursorW(nullptr, IDC_ARROW);
    wc.lpszClassName = kBigReminderClassName;
    RegisterClassExW(&wc);
}

BigReminderOverlay::~BigReminderOverlay() {
    onClosed_ = nullptr;  // the owner is going away
    Close();
}

int64_t BigReminderOverlay::SecondsLeft() const {
    return entry_.ToEpochSeconds() - ScheduleService::GetCurrentLocalDateTime().ToEpochSeconds();
}

BigReminderOverlay::Screen* BigReminderOverlay::FindScreen(HWND hwnd) {
    for (auto& sc : screens_) {
        if (sc.hwnd == hwnd) return &sc;
    }
    return nullptr;
}

void BigReminderOverlay::Show(const AppSettings& settings, PrayerKind kind, const LocalDateTime& entry,
                              int totalSeconds, std::function<void()> onClosed) {
    if (IsOpen()) {
        onClosed_ = nullptr;
        Close();
    }
    settings_ = settings;
    kind_ = kind;
    entry_ = entry;
    totalSeconds_ = std::max(60, totalSeconds);
    onClosed_ = std::move(onClosed);
    lastShownSecond_ = -1;

    int64_t left = SecondsLeft();
    int64_t lifeSec = std::clamp<int64_t>(left, 5, 60);
    closeAtTick_ = GetTickCount64() + static_cast<ULONGLONG>(lifeSec) * 1000ULL;

    std::vector<HMONITOR> monitors;
    EnumDisplayMonitors(nullptr, nullptr, CollectMonitors, reinterpret_cast<LPARAM>(&monitors));
    uint32_t accent = GetPrayerAccentArgb(kind);

    // Capture every screen first, before any overlay covers it.
    for (HMONITOR mon : monitors) {
        MONITORINFO mi{};
        mi.cbSize = sizeof(mi);
        if (!GetMonitorInfoW(mon, &mi)) continue;
        Screen sc;
        sc.bounds = mi.rcMonitor;
        UINT dpi = GetDpiForMonitorCompat(mon);
        sc.scale = dpi >= 96 ? dpi / 96.0 : 1.0;
        int w = sc.bounds.right - sc.bounds.left;
        int h = sc.bounds.bottom - sc.bounds.top;
        double fit = std::min((w * 0.94) / kCardW, (h * 0.92) / kCardH);
        double cardScale = std::min(sc.scale, fit);
        int cw = static_cast<int>(std::lround(kCardW * cardScale));
        int ch = static_cast<int>(std::lround(kCardH * cardScale));
        sc.scale = cardScale;
        sc.card = {(w - cw) / 2, (h - ch) / 2, (w - cw) / 2 + cw, (h - ch) / 2 + ch};
        if (!BuildFrostedBackground(sc.bounds, accent, sc.bgDc, sc.bgBmp, sc.bgOld)) continue;
        screens_.push_back(sc);
    }

    HINSTANCE hInst = GetModuleHandleW(nullptr);
    for (auto& sc : screens_) {
        sc.hwnd = CreateWindowExW(WS_EX_TOPMOST | WS_EX_TOOLWINDOW, kBigReminderClassName, L"PrayerBar",
                                  WS_POPUP, sc.bounds.left, sc.bounds.top,
                                  sc.bounds.right - sc.bounds.left, sc.bounds.bottom - sc.bounds.top,
                                  nullptr, nullptr, hInst, this);
    }
    screens_.erase(std::remove_if(screens_.begin(), screens_.end(), [](const Screen& sc) {
        if (sc.hwnd) return false;
        if (sc.bgOld) SelectObject(sc.bgDc, sc.bgOld);
        if (sc.bgDc) DeleteDC(sc.bgDc);
        if (sc.bgBmp) DeleteObject(sc.bgBmp);
        return true;
    }), screens_.end());
    if (screens_.empty()) {
        auto cb = std::move(onClosed_);
        onClosed_ = nullptr;
        if (cb) cb();
        return;
    }

    for (auto& sc : screens_) ShowWindow(sc.hwnd, SW_SHOWNOACTIVATE);
    HWND main = screens_.front().hwnd;
    SetForegroundWindow(main);
    SetFocus(main);
    // Esc works even when Windows refuses to bring the overlay to the foreground.
    hotkeysOn_ = RegisterHotKey(main, kEscHotkeyId, 0x4000 /* MOD_NOREPEAT */, VK_ESCAPE) != FALSE;
    SetTimer(main, kTickTimerId, 200, nullptr);
}

void BigReminderOverlay::Close() {
    if (screens_.empty()) return;
    std::vector<Screen> closing;
    closing.swap(screens_);
    HWND main = closing.front().hwnd;
    if (main) {
        KillTimer(main, kTickTimerId);
        if (hotkeysOn_) UnregisterHotKey(main, kEscHotkeyId);
    }
    hotkeysOn_ = false;
    for (auto& sc : closing) {
        if (sc.hwnd) DestroyWindow(sc.hwnd);
        if (sc.bgOld) SelectObject(sc.bgDc, sc.bgOld);
        if (sc.bgDc) DeleteDC(sc.bgDc);
        if (sc.bgBmp) DeleteObject(sc.bgBmp);
    }
    auto cb = std::move(onClosed_);
    onClosed_ = nullptr;
    if (cb) cb();
}

void BigReminderOverlay::DrawCard(Screen& sc, void* g, float ox, float oy) {
    const float s = static_cast<float>(sc.scale);
    const float cw = kCardW * s;
    const float ch = kCardH * s;
    const uint32_t accent = GetPrayerAccentArgb(kind_);
    AppLanguage lang = settings_.language;

    void* uiFam = gdip::CreateBestUiFontFamily(false);
    void* lightFam = CreateLightFontFamily();
    void* iconFam = gdip::CreateFluentIconFontFamily();

    // Frosted card
    gdip::FillRoundedRect(g, ox + 0.5f, oy + 0.5f, cw - 1.0f, ch - 1.0f, 36.0f * s, 0x1CFFFFFFu);
    gdip::FillRoundedRect(g, ox + 0.5f, oy + 0.5f, cw - 1.0f, ch - 1.0f, 36.0f * s, theme::WithAlpha(0x12u, accent));
    gdip::StrokeRoundedRect(g, ox + 0.5f, oy + 0.5f, cw - 1.0f, ch - 1.0f, 36.0f * s, 0x30FFFFFFu, std::max(1.0f, s));

    // Location
    if (!settings_.cityName.empty()) {
        float fs = 15.0f * s;
        float tw = MeasureTextWidth(g, settings_.cityName, uiFam, fs, false);
        float iconW = iconFam ? 20.0f * s : 0.0f;
        float total = std::min(cw - 48.0f * s, tw + iconW + 4.0f * s);
        float x0 = ox + (cw - total) * 0.5f;
        if (iconFam) {
            gdip::DrawTextBox(g, L"\uE707", iconFam, 14.0f * s, false, kTextSoft, x0, oy + 30.0f * s, iconW, 26.0f * s,
                              gdip::kStringAlignmentCenter, gdip::kStringAlignmentCenter);
        }
        gdip::DrawTextBox(g, settings_.cityName, uiFam, fs, false, kTextSoft, x0 + iconW + 4.0f * s, oy + 30.0f * s,
                          total - iconW - 4.0f * s + 8.0f * s, 26.0f * s,
                          gdip::kStringAlignmentNear, gdip::kStringAlignmentCenter);
    }

    // Countdown ring: trims from full (lead time) to empty (prayer time).
    int64_t left = std::max<int64_t>(0, SecondsLeft());
    float frac = std::clamp(static_cast<float>(left) / static_cast<float>(totalSeconds_), 0.0f, 1.0f);
    float d = kRingD * s;
    float rx = ox + (cw - d) * 0.5f;
    float ry = oy + kRingTop * s;
    void* pen = nullptr;
    if (gdip::GdipCreatePen1(0x24FFFFFFu, kRingStroke * s, gdip::kUnitPixel, &pen) == 0 && pen) {
        gdip::GdipDrawEllipse(g, pen, rx, ry, d, d);
        gdip::GdipDeletePen(pen);
        pen = nullptr;
    }
    if (frac > 0.0f && gdip::GdipCreatePen1(accent, kRingStroke * s, gdip::kUnitPixel, &pen) == 0 && pen) {
        if (frac >= 0.999f) {
            gdip::GdipDrawEllipse(g, pen, rx, ry, d, d);
        } else {
            gdip::GdipSetPenStartCap(pen, gdip::kLineCapRound);
            gdip::GdipSetPenEndCap(pen, gdip::kLineCapRound);
            gdip::GdipDrawArc(g, pen, rx, ry, d, d, -90.0f, 360.0f * frac);
        }
        gdip::GdipDeletePen(pen);
    }
    float cx = ox + cw * 0.5f;
    float cy = ry + d * 0.5f;
    bool night = IsNightPrayer(kind_);
    gdip::DrawFluentIcon(g, iconFam, night ? L"\uE708" : L"\uE706", uiFam, night ? L"\u263E" : L"\u2600",
                         28.0f * s, accent, cx - 30.0f * s, cy - 84.0f * s, 60.0f * s, 44.0f * s);
    gdip::DrawTextBox(g, FormatCountdown(left), lightFam, (left >= 3600 ? 46.0f : 56.0f) * s, false, kTextMain,
                      rx, cy - 40.0f * s, d, 76.0f * s, gdip::kStringAlignmentCenter, gdip::kStringAlignmentCenter);
    gdip::DrawTextBox(g, Tr(lang, StrId::BigRemLeft), uiFam, 15.0f * s, false, kTextSoft,
                      rx, cy + 38.0f * s, d, 24.0f * s, gdip::kStringAlignmentCenter, gdip::kStringAlignmentCenter);

    // Title and time
    wchar_t buf[256];
    std::wstring prayerName = GetEffectivePrayerName(kind_, settings_);
    swprintf_s(buf, Tr(lang, StrId::BigRemTitleFmt), prayerName.c_str());
    gdip::DrawTextBox(g, buf, uiFam, 27.0f * s, true, kTextMain, ox + 20.0f * s, oy + 352.0f * s, cw - 40.0f * s, 40.0f * s,
                      gdip::kStringAlignmentCenter, gdip::kStringAlignmentCenter);
    std::wstring hhmm = TimeHM{entry_.hour, entry_.minute}.FormatHHMM();
    swprintf_s(buf, Tr(lang, StrId::BigRemTimeFmt), hhmm.c_str());
    gdip::DrawTextBox(g, buf, uiFam, 17.0f * s, false, kTextSoft, ox + 20.0f * s, oy + 394.0f * s, cw - 40.0f * s, 26.0f * s,
                      gdip::kStringAlignmentCenter, gdip::kStringAlignmentCenter);

    // OK capsule
    float bw = 220.0f * s;
    float bh = 46.0f * s;
    float bx = ox + (cw - bw) * 0.5f;
    float by = oy + 446.0f * s;
    gdip::FillRoundedRect(g, bx, by, bw, bh, bh * 0.5f, accent);
    gdip::DrawTextBox(g, Tr(lang, StrId::BtnOk), uiFam, 17.0f * s, true, 0xFF1B1B1Bu, bx, by, bw, bh,
                      gdip::kStringAlignmentCenter, gdip::kStringAlignmentCenter);

    gdip::DrawTextBox(g, Tr(lang, StrId::BigRemEscHint), uiFam, 13.0f * s, false, kTextMuted,
                      ox + 20.0f * s, oy + 510.0f * s, cw - 40.0f * s, 22.0f * s,
                      gdip::kStringAlignmentCenter, gdip::kStringAlignmentCenter);

    if (iconFam) gdip::GdipDeleteFontFamily(iconFam);
    if (lightFam) gdip::GdipDeleteFontFamily(lightFam);
    if (uiFam) gdip::GdipDeleteFontFamily(uiFam);
}

void BigReminderOverlay::Paint(Screen& sc, HDC hdc, const RECT& dirty) {
    // Background outside the card straight from the cached frosted bitmap.
    int saved = SaveDC(hdc);
    ExcludeClipRect(hdc, sc.card.left, sc.card.top, sc.card.right, sc.card.bottom);
    BitBlt(hdc, dirty.left, dirty.top, dirty.right - dirty.left, dirty.bottom - dirty.top,
           sc.bgDc, dirty.left, dirty.top, SRCCOPY);
    RestoreDC(hdc, saved);

    RECT inter{};
    if (!IntersectRect(&inter, &dirty, &sc.card)) return;

    // Card through an off-screen buffer so the countdown never flickers.
    int cw = sc.card.right - sc.card.left;
    int ch = sc.card.bottom - sc.card.top;
    void* bits = nullptr;
    HBITMAP bmp = CreateDib32(hdc, cw, ch, &bits);
    if (!bmp || !bits) {
        if (bmp) DeleteObject(bmp);
        return;
    }
    HDC mem = CreateCompatibleDC(hdc);
    HGDIOBJ old = SelectObject(mem, bmp);
    BitBlt(mem, 0, 0, cw, ch, sc.bgDc, sc.card.left, sc.card.top, SRCCOPY);
    GdiFlush();
    gdip::EnsureInitialized();
    void* img = nullptr;
    void* g = nullptr;
    if (gdip::GdipCreateBitmapFromScan0(cw, ch, cw * 4, gdip::kPixelFormat32bppRGB, bits, &img) == 0 && img) {
        if (gdip::GdipGetImageGraphicsContext(img, &g) == 0 && g) {
            gdip::GdipSetSmoothingMode(g, gdip::kSmoothingModeAntiAlias);
            gdip::GdipSetTextRenderingHint(g, gdip::kTextRenderingHintAntiAlias);
            DrawCard(sc, g, 0.0f, 0.0f);
            gdip::GdipDeleteGraphics(g);
        }
        gdip::GdipDisposeImage(img);
    }
    BitBlt(hdc, sc.card.left, sc.card.top, cw, ch, mem, 0, 0, SRCCOPY);
    SelectObject(mem, old);
    DeleteObject(bmp);
    DeleteDC(mem);
}

LRESULT CALLBACK BigReminderOverlay::WndProcStatic(HWND hWnd, UINT msg, WPARAM wParam, LPARAM lParam) {
    BigReminderOverlay* self = nullptr;
    if (msg == WM_NCCREATE) {
        auto* cs = reinterpret_cast<CREATESTRUCTW*>(lParam);
        self = static_cast<BigReminderOverlay*>(cs->lpCreateParams);
        SetWindowLongPtrW(hWnd, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(self));
    } else {
        self = reinterpret_cast<BigReminderOverlay*>(GetWindowLongPtrW(hWnd, GWLP_USERDATA));
    }
    return self ? self->WndProc(hWnd, msg, wParam, lParam) : DefWindowProcW(hWnd, msg, wParam, lParam);
}

LRESULT BigReminderOverlay::WndProc(HWND hWnd, UINT msg, WPARAM wParam, LPARAM lParam) {
    switch (msg) {
        case WM_ERASEBKGND:
            return 1;

        case WM_PAINT: {
            PAINTSTRUCT ps{};
            HDC hdc = BeginPaint(hWnd, &ps);
            if (Screen* sc = FindScreen(hWnd)) Paint(*sc, hdc, ps.rcPaint);
            EndPaint(hWnd, &ps);
            return 0;
        }

        case WM_TIMER:
            if (wParam == kTickTimerId) {
                if (GetTickCount64() >= closeAtTick_) {
                    Close();
                    return 0;
                }
                int64_t left = SecondsLeft();
                if (left != lastShownSecond_) {
                    lastShownSecond_ = left;
                    for (auto& sc : screens_) InvalidateRect(sc.hwnd, &sc.card, FALSE);
                }
            }
            return 0;

        case WM_HOTKEY:
            if (wParam == static_cast<WPARAM>(kEscHotkeyId)) Close();
            return 0;

        case WM_KEYDOWN:
            if (wParam == VK_ESCAPE || wParam == VK_RETURN || wParam == VK_SPACE) Close();
            return 0;

        case WM_LBUTTONUP:
        case WM_RBUTTONUP:
            Close();
            return 0;

        case WM_MOUSEACTIVATE:
            return MA_ACTIVATE;

        case WM_DISPLAYCHANGE:
            Close();
            return 0;

        case WM_CLOSE:
            Close();
            return 0;
    }
    return DefWindowProcW(hWnd, msg, wParam, lParam);
}

} // namespace vakit
