// Minimal stand-in so the shared C++ core compiles on macOS. Not a Windows emulation:
// the two converters are only declared (utf_util.h references them; nothing on macOS calls them).
#pragma once
#include <cwchar>
#include <cwctype>

#define CP_UTF8 65001
int MultiByteToWideChar(unsigned, unsigned long, const char*, int, wchar_t*, int);
int WideCharToMultiByte(unsigned, unsigned long, const wchar_t*, int, char*, int, const char*, int*);

// i18n.cpp's "follow the system" branch; the Mac resolves the language in Swift and never passes Auto.
typedef unsigned short LANGID;
typedef unsigned short WORD;
inline LANGID GetUserDefaultUILanguage() { return 0; }
#define PRIMARYLANGID(id) ((id) & 0x3ff)
#define LANG_ARABIC 0x01
#define LANG_GERMAN 0x07
#define LANG_ENGLISH 0x09
#define LANG_SPANISH 0x0a
#define LANG_FRENCH 0x0c
#define LANG_RUSSIAN 0x19
#define LANG_URDU 0x20
#define LANG_INDONESIAN 0x21
#define LANG_TURKISH 0x1f
#define LANG_PERSIAN 0x29
#define LANG_MALAY 0x3e
#define LANG_BENGALI 0x45

inline wchar_t* CharUpperW(wchar_t* text) {
    for (wchar_t* c = text; *c; ++c) *c = static_cast<wchar_t>(std::towupper(*c));
    return text;
}

#define swprintf_s(buf, ...) std::swprintf(buf, sizeof(buf) / sizeof((buf)[0]), __VA_ARGS__)
