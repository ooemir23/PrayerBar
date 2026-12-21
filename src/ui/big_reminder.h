#pragma once

#include "../core/models.h"

#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>

#include <functional>
#include <vector>

namespace vakit {

// Full-screen prayer reminder (port of the macOS BigReminder): a frosted, dimmed copy of each
// screen with a countdown ring in the prayer's color. Closes on click, Esc/Enter/Space or after
// max(5, min(60, seconds to the prayer)) seconds; onClosed runs once when it goes away.
class BigReminderOverlay {
public:
    BigReminderOverlay();
    ~BigReminderOverlay();

    // totalSeconds: the reminder's lead time, so the ring starts full and trims to the prayer.
    void Show(const AppSettings& settings, PrayerKind kind, const LocalDateTime& entry, int totalSeconds,
              std::function<void()> onClosed);
    void Close();
    bool IsOpen() const { return !screens_.empty(); }

private:
    struct Screen {
        HWND hwnd = nullptr;
        RECT bounds{};         // monitor rect, physical pixels
        double scale = 1.0;    // monitor DPI / 96
        HDC bgDc = nullptr;    // frosted background, same size as bounds
        HBITMAP bgBmp = nullptr;
        HGDIOBJ bgOld = nullptr;
        RECT card{};           // client coordinates
    };

    static LRESULT CALLBACK WndProcStatic(HWND hWnd, UINT msg, WPARAM wParam, LPARAM lParam);
    LRESULT WndProc(HWND hWnd, UINT msg, WPARAM wParam, LPARAM lParam);
    void Paint(Screen& sc, HDC hdc, const RECT& dirty);
    void DrawCard(Screen& sc, void* g, float ox, float oy);
    int64_t SecondsLeft() const;
    Screen* FindScreen(HWND hwnd);

    std::vector<Screen> screens_;
    AppSettings settings_{};
    PrayerKind kind_ = PrayerKind::Ogle;
    LocalDateTime entry_{};
    int totalSeconds_ = 900;
    int64_t lastShownSecond_ = -1;
    ULONGLONG closeAtTick_ = 0;
    bool hotkeysOn_ = false;
    std::function<void()> onClosed_;
};

} // namespace vakit
