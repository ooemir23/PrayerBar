#pragma once

#include <functional>
#include <string>
#include <vector>

namespace vakit {

// Windows 10/11 toast with optional "Mute Adhan" button and automatic audio stop on user dismissal.
bool ShowModernToast(
    const std::wstring& title,
    const std::wstring& body,
    bool silent,
    const std::wstring& stopButtonLabel = L"",
    std::function<void()> onStopAudio = nullptr);

struct ToastButton {
    std::wstring label;
    std::wstring argument;
};

// Silent toast with custom buttons. onActivated gets the clicked button's argument, or
// bodyArgument when the toast itself is clicked. It runs on a background thread: post to a window.
bool ShowActionToast(
    const std::wstring& title,
    const std::wstring& body,
    const std::wstring& bodyArgument,
    const std::vector<ToastButton>& buttons,
    std::function<void(const std::wstring& argument)> onActivated);

} // namespace vakit
