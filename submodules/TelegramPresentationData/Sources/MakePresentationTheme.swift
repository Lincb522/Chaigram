import Foundation
import UIKit
import Postbox
import TelegramUIPreferences
import TelegramCore

/// Neutral: your own messages in quiet gray bubbles.
public func neutralOutgoingBubbleColor(dark: Bool) -> UInt32 {
    return dark ? 0x2f2f2f : 0xf4f4f4
}

/// Only the bubbles are gray: the night half keeps Telegram's blue accent instead of Night's white.
private let neutralNightAccentColor = UIColor(rgb: 0x3e88f7)

private func makeDefaultNeutralPresentationTheme(dark: Bool, extendingThemeReference: PresentationThemeReference?, serviceBackgroundColor: UIColor?, preview: Bool) -> PresentationTheme {
    let reference = extendingThemeReference ?? .builtin(dark ? .neutralNight : .neutral)
    let theme: PresentationTheme
    if dark {
        theme = customizeDefaultDarkPresentationTheme(theme: makeDefaultDarkPresentationTheme(extendingThemeReference: reference, preview: preview), editing: true, title: nil, accentColor: neutralNightAccentColor, backgroundColors: [], bubbleColors: [neutralOutgoingBubbleColor(dark: true)], animateBubbleColors: false, wallpaper: .color(0x000000))
    } else {
        theme = customizeDefaultDayTheme(theme: makeDefaultDayPresentationTheme(extendingThemeReference: reference, serviceBackgroundColor: serviceBackgroundColor, day: true, preview: preview), editing: true, title: nil, accentColor: nil, outgoingAccentColor: nil, backgroundColors: [], bubbleColors: [neutralOutgoingBubbleColor(dark: false)], animateBubbleColors: false, serviceBackgroundColor: serviceBackgroundColor)
    }
    return neutralizedOutgoingColors(theme)
}

/// Gives your own messages the colors the other side's have: tints derived from a gray bubble are too pale for text,
/// links and controls. The bubble itself keeps its own fill; read checks take the accent, as on Telegram's light bubbles.
func neutralizedOutgoingColors(_ theme: PresentationTheme) -> PresentationTheme {
    let message = theme.chat.message
    let incoming = message.incoming
    let outgoing = message.outgoing.withUpdated(primaryTextColor: incoming.primaryTextColor, secondaryTextColor: incoming.secondaryTextColor, linkTextColor: incoming.linkTextColor, linkHighlightColor: incoming.linkHighlightColor, scamColor: incoming.scamColor, textHighlightColor: incoming.textHighlightColor, accentTextColor: incoming.accentTextColor, accentControlColor: incoming.accentControlColor, accentControlDisabledColor: incoming.accentControlDisabledColor, mediaActiveControlColor: incoming.mediaActiveControlColor, mediaInactiveControlColor: incoming.mediaInactiveControlColor, pendingActivityColor: incoming.pendingActivityColor, fileTitleColor: incoming.fileTitleColor, fileDescriptionColor: incoming.fileDescriptionColor, fileDurationColor: incoming.fileDurationColor, mediaPlaceholderColor: incoming.mediaPlaceholderColor, polls: incoming.polls, textSelectionColor: incoming.textSelectionColor, textSelectionKnobColor: incoming.textSelectionKnobColor)
    return theme.withUpdated(chat: theme.chat.withUpdated(message: message.withUpdated(outgoing: outgoing, outgoingCheckColor: incoming.accentControlColor)))
}

public func makeDefaultPresentationTheme(reference: PresentationBuiltinThemeReference, extendingThemeReference: PresentationThemeReference? = nil, serviceBackgroundColor: UIColor?, preview: Bool = false) -> PresentationTheme {
    let theme: PresentationTheme
    switch reference {
        case .dayClassic:
            theme = makeDefaultDayPresentationTheme(extendingThemeReference: extendingThemeReference, serviceBackgroundColor: serviceBackgroundColor, day: false, preview: preview)
        case .day:
            theme = makeDefaultDayPresentationTheme(extendingThemeReference: extendingThemeReference, serviceBackgroundColor: serviceBackgroundColor, day: true, preview: preview)
        case .night:
            theme = makeDefaultDarkPresentationTheme(extendingThemeReference: extendingThemeReference, preview: preview)
        case .nightAccent:
            theme = makeDefaultDarkTintedPresentationTheme(extendingThemeReference: extendingThemeReference, preview: preview)
        case .neutral:
            theme = makeDefaultNeutralPresentationTheme(dark: false, extendingThemeReference: extendingThemeReference, serviceBackgroundColor: serviceBackgroundColor, preview: preview)
        case .neutralNight:
            theme = makeDefaultNeutralPresentationTheme(dark: true, extendingThemeReference: extendingThemeReference, serviceBackgroundColor: serviceBackgroundColor, preview: preview)
    }
    return theme
}

public func customizePresentationTheme(_ theme: PresentationTheme, editing: Bool, title: String? = nil, accentColor: UIColor?, outgoingAccentColor: UIColor?, backgroundColors: [UInt32], bubbleColors: [UInt32], animateBubbleColors: Bool?, wallpaper: TelegramWallpaper? = nil, baseColor: PresentationThemeBaseColor? = nil) -> PresentationTheme {
    if accentColor == nil && bubbleColors.isEmpty && backgroundColors.isEmpty && wallpaper == nil {
        return theme
    }
    switch theme.referenceTheme {
        case .day, .dayClassic, .neutral:
            return customizeDefaultDayTheme(theme: theme, editing: editing, title: title, accentColor: accentColor, outgoingAccentColor: outgoingAccentColor, backgroundColors: backgroundColors, bubbleColors: bubbleColors, animateBubbleColors: animateBubbleColors ?? false, wallpaper: wallpaper, serviceBackgroundColor: nil)
        case .night, .neutralNight:
            return customizeDefaultDarkPresentationTheme(theme: theme, editing: editing, title: title, accentColor: accentColor, backgroundColors: backgroundColors, bubbleColors: bubbleColors, animateBubbleColors: animateBubbleColors ?? false, wallpaper: wallpaper, baseColor: baseColor)
        case .nightAccent:
            return customizeDefaultDarkTintedPresentationTheme(theme: theme, editing: editing, title: title, accentColor: accentColor, backgroundColors: backgroundColors, bubbleColors: bubbleColors, animateBubbleColors: animateBubbleColors ?? false, wallpaper: wallpaper, baseColor: baseColor)
    }
}

public func makePresentationTheme(settings: TelegramThemeSettings, title: String? = nil, serviceBackgroundColor: UIColor? = nil) -> PresentationTheme? {
    let defaultTheme = makeDefaultPresentationTheme(reference: PresentationBuiltinThemeReference(baseTheme: settings.baseTheme), extendingThemeReference: nil, serviceBackgroundColor: serviceBackgroundColor, preview: false)
    return customizePresentationTheme(defaultTheme, editing: true, title: title, accentColor: UIColor(argb: settings.accentColor), outgoingAccentColor: settings.outgoingAccentColor.flatMap { UIColor(argb: $0) }, backgroundColors: [], bubbleColors: settings.messageColors, animateBubbleColors: settings.animateMessageColors, wallpaper: settings.wallpaper)
}

public func makePresentationTheme(cloudTheme: TelegramTheme, dark: Bool = false) -> PresentationTheme? {
    let settings: TelegramThemeSettings?
    if let exactSettings = cloudTheme.settings?.first(where: { dark ? ($0.baseTheme == .night || $0.baseTheme == .tinted) : ($0.baseTheme == .classic || $0.baseTheme == .day) }) {
        settings = exactSettings
    } else if let firstSettings = cloudTheme.settings?.first {
        settings = firstSettings
    } else {
        settings = nil
    }
    guard let settings else {
        return nil
    }
    let defaultTheme = makeDefaultPresentationTheme(reference: PresentationBuiltinThemeReference(baseTheme: settings.baseTheme), extendingThemeReference: .cloud(PresentationCloudTheme(theme: cloudTheme, resolvedWallpaper: nil, creatorAccountId: nil)), serviceBackgroundColor: nil, preview: false)
    return customizePresentationTheme(defaultTheme, editing: true, accentColor: UIColor(argb: settings.accentColor), outgoingAccentColor: settings.outgoingAccentColor.flatMap { UIColor(argb: $0) }, backgroundColors: [], bubbleColors: settings.messageColors, animateBubbleColors: settings.animateMessageColors, wallpaper: settings.wallpaper)
}

public func makePresentationTheme(chatTheme: ChatTheme, dark: Bool = false) -> PresentationTheme? {
    guard case let .gift(_, themeSettings) = chatTheme else {
        return nil
    }
    let settings: TelegramThemeSettings?
    if let exactSettings = themeSettings.first(where: { dark ? ($0.baseTheme == .night || $0.baseTheme == .tinted) : ($0.baseTheme == .classic || $0.baseTheme == .day) }) {
        settings = exactSettings
    } else if let firstSettings = themeSettings.first {
        settings = firstSettings
    } else {
        settings = nil
    }
    guard let settings else {
        return nil
    }
    let defaultTheme = makeDefaultPresentationTheme(reference: PresentationBuiltinThemeReference(baseTheme: settings.baseTheme), serviceBackgroundColor: nil, preview: false)
    let theme = customizePresentationTheme(defaultTheme, editing: false, accentColor: UIColor(rgb: settings.accentColor), outgoingAccentColor: settings.outgoingAccentColor.flatMap { UIColor(rgb: $0) }, backgroundColors: [], bubbleColors: settings.messageColors, animateBubbleColors: settings.animateMessageColors, wallpaper: settings.wallpaper)
    if case let .gift(starGiftValue, _) = chatTheme {
        theme.starGift = starGiftValue
    }
    return theme
}

public func makePresentationTheme(cloudTheme: TelegramTheme, baseTheme: TelegramBaseTheme? = nil) -> PresentationTheme? {
    let settings: TelegramThemeSettings?
    if let exactSettings = cloudTheme.settings?.first(where: { $0.baseTheme == baseTheme }) {
        settings = exactSettings
    } else if let firstSettings = cloudTheme.settings?.first {
        settings = firstSettings
    } else {
        settings = nil
    }
    guard let settings = settings else {
        return nil
    }
    let defaultTheme = makeDefaultPresentationTheme(reference: PresentationBuiltinThemeReference(baseTheme: settings.baseTheme), extendingThemeReference: nil, serviceBackgroundColor: nil, preview: false)
    return customizePresentationTheme(defaultTheme, editing: true, accentColor: UIColor(argb: settings.accentColor), outgoingAccentColor: settings.outgoingAccentColor.flatMap { UIColor(argb: $0) }, backgroundColors: [], bubbleColors: settings.messageColors, animateBubbleColors: settings.animateMessageColors, wallpaper: settings.wallpaper)
}

public func makePresentationTheme(mediaBox: MediaBox, themeReference: PresentationThemeReference, baseTheme: TelegramBaseTheme? = nil, extendingThemeReference: PresentationThemeReference? = nil, accentColor: UIColor? = nil, outgoingAccentColor: UIColor? = nil, backgroundColors: [UInt32] = [], bubbleColors: [UInt32] = [], chaigramAccent: PresentationThemeAccentColor? = nil, animateBubbleColors: Bool? = nil, wallpaper: TelegramWallpaper? = nil, baseColor: PresentationThemeBaseColor? = nil, serviceBackgroundColor: UIColor? = nil, preview: Bool = false) -> PresentationTheme? {
    var accentColor = accentColor
    if accentColor == .clear {
        accentColor = nil
    }
    let theme: PresentationTheme
    switch themeReference {
        case let .builtin(reference):
            let defaultTheme = makeDefaultPresentationTheme(reference: reference, extendingThemeReference: extendingThemeReference, serviceBackgroundColor: serviceBackgroundColor, preview: preview)
            // Neutral keeps its gray bubbles under a picked accent, which would otherwise color them.
            if reference.isNeutral && bubbleColors.isEmpty && accentColor != nil {
                let customizedTheme = customizePresentationTheme(defaultTheme, editing: true, accentColor: accentColor, outgoingAccentColor: outgoingAccentColor, backgroundColors: backgroundColors, bubbleColors: [neutralOutgoingBubbleColor(dark: reference == .neutralNight)], animateBubbleColors: animateBubbleColors, wallpaper: wallpaper ?? (reference == .neutralNight ? .color(0x000000) : nil), baseColor: baseColor)
                theme = neutralizedOutgoingColors(customizedTheme)
            } else {
                theme = customizePresentationTheme(defaultTheme, editing: true, accentColor: accentColor, outgoingAccentColor: outgoingAccentColor, backgroundColors: backgroundColors, bubbleColors: bubbleColors, animateBubbleColors: animateBubbleColors, wallpaper: wallpaper, baseColor: baseColor)
            }
        case let .local(info):
            if let path = mediaBox.completedResourcePath(info.resource), let data = try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedRead), let loadedTheme = makePresentationTheme(data: data, themeReference: themeReference, resolvedWallpaper: info.resolvedWallpaper) {
                theme = customizePresentationTheme(loadedTheme, editing: false, accentColor: accentColor, outgoingAccentColor: outgoingAccentColor, backgroundColors: backgroundColors, bubbleColors: bubbleColors, animateBubbleColors: animateBubbleColors, wallpaper: wallpaper)
            } else {
                return nil
            }
        case let .cloud(info):
            let settings: TelegramThemeSettings?
            if let exactSettings = info.theme.settings?.first(where: { $0.baseTheme == baseTheme }) {
                settings = exactSettings
            } else if let firstSettings = info.theme.settings?.first {
                settings = firstSettings
            } else {
                settings = nil
            }
            if let settings = settings {
                if let loadedTheme = makePresentationTheme(mediaBox: mediaBox, themeReference: .builtin(PresentationBuiltinThemeReference(baseTheme: settings.baseTheme)), extendingThemeReference: themeReference, accentColor: accentColor ?? UIColor(argb: settings.accentColor), outgoingAccentColor: outgoingAccentColor ?? settings.outgoingAccentColor.flatMap { UIColor(argb: $0) }, backgroundColors: [], bubbleColors: bubbleColors.isEmpty ? settings.messageColors : bubbleColors, animateBubbleColors: animateBubbleColors ?? settings.animateMessageColors, wallpaper: wallpaper ?? settings.wallpaper, serviceBackgroundColor: serviceBackgroundColor, preview: preview) {
                    theme = loadedTheme
                } else {
                    return nil
                }
            } else if let file = info.theme.file, let path = mediaBox.completedResourcePath(file.resource), let data = try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedRead), let loadedTheme = makePresentationTheme(data: data, themeReference: themeReference, resolvedWallpaper: info.resolvedWallpaper) {
                theme = customizePresentationTheme(loadedTheme, editing: false, accentColor: accentColor, outgoingAccentColor: outgoingAccentColor, backgroundColors: backgroundColors, bubbleColors: bubbleColors, animateBubbleColors: animateBubbleColors, wallpaper: wallpaper)
            } else {
                return nil
            }
    }
    // Match only a selected built-in preset, never a downloaded, per-chat or custom theme.
    if case let .builtin(reference) = themeReference,
       reference == .day || reference == .dayClassic || reference == .night,
       extendingThemeReference == nil, baseColor == .preset,
       let surface = ChaigramBubbleSurface(rawValue: bubbleColors.count),
       let accentColor = accentColor,
       let preset = ChaigramBubble.palette(dark: reference == .night).first(where: {
           value in
           bubbleColors.allSatisfy({ $0 == value.sent }) && UIColor(rgb: value.accent) == accentColor
       }) {
        let dark = reference == .night
        let edit: [UInt32]?
        if let active = chaigramAccent, active.index == preset.index, ChaigramBubbleSurface.selected(active, dark: dark) == surface {
            edit = active.chaigramDraft(dark: dark)
        } else {
            edit = nil
        }
        return preset.applying(to: theme, surface: surface, dark: dark, edit: edit)
    }
    return theme
}

/// Where the chat's look rule (`resolveChatLook`, `ChatLook.swift`) loads themes' files from: the account manager's
/// media box, held here so the rule and its callers (the profile is Postbox-free) need not import Postbox.
public struct ChatLookThemeResources {
    let mediaBox: MediaBox

    public init(mediaBox: MediaBox) {
        self.mediaBox = mediaBox
    }
}

/// The theme with bubble mode off, built once from the mode's own theme choice and recoloured for the plain page. Both
/// presentation-data entry points call it, so the first frame and every later update show the same theme.
public func makeBubblelessPresentationTheme(mediaBox: MediaBox, themeSettings: PresentationThemeSettings, autoNightModeTriggered: Bool) -> PresentationTheme {
    let reference: PresentationThemeReference
    var preferredBaseTheme: TelegramBaseTheme?
    if autoNightModeTriggered {
        reference = themeSettings.currentModeAutomaticThemeSwitchSetting.theme
        if let baseTheme = themeSettings.themePreferredBaseTheme[reference.index], [.night, .tinted].contains(baseTheme) {
            preferredBaseTheme = baseTheme
        } else {
            preferredBaseTheme = .night
        }
    } else {
        reference = themeSettings.currentModeTheme
        if let baseTheme = themeSettings.themePreferredBaseTheme[reference.index], [.classic, .day].contains(baseTheme) {
            preferredBaseTheme = baseTheme
        }
    }
    
    let storedColors = themeSettings.themeSpecificAccentColors[reference.index]
    var colors = storedColors
    // As with bubbles, Night at night without colours of its own takes Telegram's blue.
    if autoNightModeTriggered && reference == .builtin(.night) && colors == nil {
        colors = PresentationThemeAccentColor(baseColor: .blue)
    }
    if let current = colors, current.baseColor == .theme {
        colors = nil
    }
    
    // Outgoing bubbles: the theme's own bubble colours; a builtin theme without colours of its own is light green
    // rather than the colour its wallpaper was made for; Neutral keeps its gray.
    let bubbleColors: [UInt32]
    var wallpaper = colors?.wallpaper
    if let colors, !colors.customBubbleColors.isEmpty {
        bubbleColors = colors.customBubbleColors
    } else if case let .builtin(builtin) = reference, !builtin.isNeutral, storedColors == nil || storedColors?.baseColor == .theme {
        bubbleColors = bubblelessDefaultOutgoingBubbleColors(dark: builtin == .night || builtin == .nightAccent)
        wallpaper = nil
    } else {
        bubbleColors = []
    }
    
    // The recolouring replaces every service colour the plain page shows, so no service colour is derived from a
    // wallpaper here.
    let theme = makePresentationTheme(mediaBox: mediaBox, themeReference: reference, baseTheme: preferredBaseTheme, accentColor: colors?.colorFor(baseTheme: preferredBaseTheme ?? .day), bubbleColors: bubbleColors, wallpaper: wallpaper, baseColor: colors?.baseColor, serviceBackgroundColor: nil) ?? defaultPresentationTheme
    return bubblelessPresentationTheme(theme)
}

// MARK: - Chaigram 26044 bubble palettes and outlines

public enum ChaigramBubbleSurface: Int, CaseIterable {
    case skyComic = 1
    case popSticker = 2
    case liquidGlass = 3

    public var title: String {
        switch self {
        case .skyComic: return "轻漫晴空"
        case .popSticker: return "波普贴纸"
        case .liquidGlass: return "通透玻璃"
        }
    }

    public static func selected(_ color: PresentationThemeAccentColor?, dark: Bool) -> Self? {
        guard let color = color, color.baseColor == .preset,
              let style = Self(rawValue: color.bubbleColors.count),
              let bubble = ChaigramBubble.palette(dark: dark).first(where: { $0.index == color.index }),
              bubble.accent == color.accentColor,
              color.bubbleColors.allSatisfy({ $0 == bubble.sent }) else { return nil }
        return style
    }

    // Keep the legacy preset ID and its wallpaper. Repeated flat stops serialize with
    // Telegram's native accent settings; unmodified clients see a single solid color.
    public func selecting(_ color: PresentationThemeAccentColor, dark: Bool) -> PresentationThemeAccentColor {
        guard Self.selected(color, dark: dark) != nil, let fill = color.bubbleColors.first else { return color }
        var copy = color
        copy.bubbleColors = Array(repeating: fill, count: self.rawValue)
        return copy
    }
}

private struct ChaigramBubble {
    let index: Int32
    let accent: UInt32
    let sent: UInt32
    let sentInk: UInt32
    let received: UInt32
    let receivedInk: UInt32
    let sentMeta: UIColor
    let receivedMeta: UIColor
    let glassSent: UIColor
    let glassReceived: UIColor

    static func palette(dark: Bool) -> [ChaigramBubble] {
        if dark {
            return [
                // 柴信晴空
                ChaigramBubble(
                    index: 641,
                    accent: 0x78CCFF,
                    sent: 0x1D74CC,
                    sentInk: 0xFFFFFF,
                    received: 0x382D24,
                    receivedInk: 0xFBF4EC,
                    sentMeta: UIColor(rgb: 0xFFFFFF).withAlphaComponent(0.78),
                    receivedMeta: UIColor(rgb: 0xE2CBB2).withAlphaComponent(0.68),
                    glassSent: .clear,
                    glassReceived: UIColor(rgb: 0xFFB86B).withAlphaComponent(0.28)
                ),
                // 柴柴暖橘
                ChaigramBubble(
                    index: 642,
                    accent: 0xFFD9A8,
                    sent: 0xB5621A,
                    sentInk: 0xFFF8EF,
                    received: 0x2C3648,
                    receivedInk: 0xF2F7FF,
                    sentMeta: UIColor(rgb: 0xFFFFFF).withAlphaComponent(0.78),
                    receivedMeta: UIColor(rgb: 0xC4DCF4).withAlphaComponent(0.68),
                    glassSent: .clear,
                    glassReceived: UIColor(rgb: 0x8CC4FF).withAlphaComponent(0.28)
                ),
                // 腮红桃柴
                ChaigramBubble(
                    index: 643,
                    accent: 0xFF8DA0,
                    sent: 0x532635,
                    sentInk: 0xFFF2F5,
                    received: 0x2A2420,
                    receivedInk: 0xFBF5EE,
                    sentMeta: UIColor(rgb: 0xFCCCDA).withAlphaComponent(0.74),
                    receivedMeta: UIColor(rgb: 0xE0CEBC).withAlphaComponent(0.64),
                    glassSent: .clear,
                    glassReceived: UIColor(rgb: 0xFFCC9E).withAlphaComponent(0.18)
                ),
                // 元气星黄
                ChaigramBubble(
                    index: 644,
                    accent: 0xD4AD24,
                    sent: 0xD4AD24,
                    sentInk: 0x142235,
                    received: 0x152640,
                    receivedInk: 0xF3F8FF,
                    sentMeta: UIColor(rgb: 0x142235).withAlphaComponent(0.72),
                    receivedMeta: UIColor(rgb: 0xCCE0FA).withAlphaComponent(0.66),
                    glassSent: UIColor(rgb: 0x142235).withAlphaComponent(0.24),
                    glassReceived: UIColor(rgb: 0xDCEBFF).withAlphaComponent(0.26)
                ),
                // 晴空纯蓝
                ChaigramBubble(
                    index: 645,
                    accent: 0x1E6FD9,
                    sent: 0x1E6FD9,
                    sentInk: 0xF7FBFF,
                    received: 0x243852,
                    receivedInk: 0xF2F7FD,
                    sentMeta: UIColor(rgb: 0xFFFFFF).withAlphaComponent(0.78),
                    receivedMeta: UIColor(rgb: 0xC3DCF5).withAlphaComponent(0.66),
                    glassSent: .clear,
                    glassReceived: UIColor(rgb: 0x6BB8FF).withAlphaComponent(0.28)
                ),
                // 海盐薄荷
                ChaigramBubble(
                    index: 646,
                    accent: 0x5EEAD4,
                    sent: 0x174B4A,
                    sentInk: 0xECFAF8,
                    received: 0x1D292A,
                    receivedInk: 0xEDF5F4,
                    sentMeta: UIColor(rgb: 0xB0EBE4).withAlphaComponent(0.72),
                    receivedMeta: UIColor(rgb: 0xB8D4D4).withAlphaComponent(0.62),
                    glassSent: .clear,
                    glassReceived: UIColor(rgb: 0xA4D8D6).withAlphaComponent(0.16)
                ),
                // 京都焙茶
                ChaigramBubble(
                    index: 647,
                    accent: 0x9AD48E,
                    sent: 0x24382A,
                    sentInk: 0xF0F6EC,
                    received: 0x2B251F,
                    receivedInk: 0xF6EFE6,
                    sentMeta: UIColor(rgb: 0xBED8B8).withAlphaComponent(0.7),
                    receivedMeta: UIColor(rgb: 0xD8C8B4).withAlphaComponent(0.64),
                    glassSent: .clear,
                    glassReceived: UIColor(rgb: 0xDAC4A6).withAlphaComponent(0.18)
                ),
                // 冰川雾蓝
                ChaigramBubble(
                    index: 648,
                    accent: 0x9CD0FF,
                    sent: 0x36587C,
                    sentInk: 0xF2F7FC,
                    received: 0x283241,
                    receivedInk: 0xEFF5FC,
                    sentMeta: UIColor(rgb: 0xC8DCEF).withAlphaComponent(0.76),
                    receivedMeta: UIColor(rgb: 0xBFD3E8).withAlphaComponent(0.66),
                    glassSent: .clear,
                    glassReceived: UIColor(rgb: 0x9BC8F2).withAlphaComponent(0.26)
                ),
                // 青提浅草
                ChaigramBubble(
                    index: 649,
                    accent: 0x8EEBAE,
                    sent: 0x256640,
                    sentInk: 0xF1FBF4,
                    received: 0x233B30,
                    receivedInk: 0xF0FAF3,
                    sentMeta: UIColor(rgb: 0xC4EBD1).withAlphaComponent(0.76),
                    receivedMeta: UIColor(rgb: 0xBEE0C9).withAlphaComponent(0.66),
                    glassSent: .clear,
                    glassReceived: UIColor(rgb: 0x7EE2A0).withAlphaComponent(0.28)
                ),
                // 丁香雾紫
                ChaigramBubble(
                    index: 650,
                    accent: 0xC6B6FF,
                    sent: 0x4E3E8C,
                    sentInk: 0xF6F3FF,
                    received: 0x312B4E,
                    receivedInk: 0xF5F2FF,
                    sentMeta: UIColor(rgb: 0xD6CDFA).withAlphaComponent(0.76),
                    receivedMeta: UIColor(rgb: 0xD0C7F2).withAlphaComponent(0.66),
                    glassSent: .clear,
                    glassReceived: UIColor(rgb: 0xBCA8FF).withAlphaComponent(0.28)
                ),
                // 极简素墨
                ChaigramBubble(
                    index: 651,
                    accent: 0xE2EAF6,
                    sent: 0x434E61,
                    sentInk: 0xF7F9FC,
                    received: 0x2B323E,
                    receivedInk: 0xF2F5FA,
                    sentMeta: UIColor(rgb: 0xFFFFFF).withAlphaComponent(0.74),
                    receivedMeta: UIColor(rgb: 0xFFFFFF).withAlphaComponent(0.62),
                    glassSent: .clear,
                    glassReceived: UIColor(rgb: 0xFFFFFF).withAlphaComponent(0.22)
                )
            ]
        }
        return [
            // 柴信晴空
            ChaigramBubble(
                index: 641,
                accent: 0x1E90F5,
                sent: 0x1E90F5,
                sentInk: 0xFFFFFF,
                received: 0xFFF5E6,
                receivedInk: 0x2A1D0F,
                sentMeta: UIColor(rgb: 0xFFFFFF).withAlphaComponent(0.84),
                receivedMeta: UIColor(rgb: 0x8A5D2E).withAlphaComponent(0.68),
                glassSent: .clear,
                glassReceived: UIColor(rgb: 0xD99345).withAlphaComponent(0.36)
            ),
            // 柴柴暖橘
            ChaigramBubble(
                index: 642,
                accent: 0xF08B2D,
                sent: 0xF08B2D,
                sentInk: 0xFFFFFF,
                received: 0xFFFDF8,
                receivedInk: 0x2C2014,
                sentMeta: UIColor(rgb: 0xFFFFFF).withAlphaComponent(0.84),
                receivedMeta: UIColor(rgb: 0x805A34).withAlphaComponent(0.66),
                glassSent: .clear,
                glassReceived: UIColor(rgb: 0xDF9448).withAlphaComponent(0.34)
            ),
            // 腮红桃柴
            ChaigramBubble(
                index: 643,
                accent: 0xD9465D,
                sent: 0xFFE6EC,
                sentInk: 0x3B1622,
                received: 0xFFF7EE,
                receivedInk: 0x2E2218,
                sentMeta: UIColor(rgb: 0x9C3852).withAlphaComponent(0.66),
                receivedMeta: UIColor(rgb: 0x806044).withAlphaComponent(0.62),
                glassSent: UIColor(rgb: 0xD9465D).withAlphaComponent(0.24),
                glassReceived: UIColor(rgb: 0xC69A72).withAlphaComponent(0.24)
            ),
            // 元气星黄
            ChaigramBubble(
                index: 644,
                accent: 0x142235,
                sent: 0xFFE14D,
                sentInk: 0x142235,
                received: 0xFFFDF7,
                receivedInk: 0x142235,
                sentMeta: UIColor(rgb: 0x142235).withAlphaComponent(0.66),
                receivedMeta: UIColor(rgb: 0x142235).withAlphaComponent(0.56),
                glassSent: UIColor(rgb: 0x142235).withAlphaComponent(0.24),
                glassReceived: UIColor(rgb: 0x142235).withAlphaComponent(0.24)
            ),
            // 晴空纯蓝
            ChaigramBubble(
                index: 645,
                accent: 0x1A7FF0,
                sent: 0x1A7FF0,
                sentInk: 0xFFFFFF,
                received: 0xFFFFFF,
                receivedInk: 0x0E2238,
                sentMeta: UIColor(rgb: 0xFFFFFF).withAlphaComponent(0.82),
                receivedMeta: UIColor(rgb: 0x2F5E8C).withAlphaComponent(0.62),
                glassSent: .clear,
                glassReceived: UIColor(rgb: 0x3B82C4).withAlphaComponent(0.26)
            ),
            // 海盐薄荷
            ChaigramBubble(
                index: 646,
                accent: 0x0B8A86,
                sent: 0xD8F5F0,
                sentInk: 0x0B2D2B,
                received: 0xF5F6EE,
                receivedInk: 0x20261D,
                sentMeta: UIColor(rgb: 0x126C66).withAlphaComponent(0.66),
                receivedMeta: UIColor(rgb: 0x5E6854).withAlphaComponent(0.62),
                glassSent: UIColor(rgb: 0x0B8A86).withAlphaComponent(0.24),
                glassReceived: UIColor(rgb: 0x748878).withAlphaComponent(0.22)
            ),
            // 京都焙茶
            ChaigramBubble(
                index: 647,
                accent: 0x487035,
                sent: 0xE4ECD9,
                sentInk: 0x1D2918,
                received: 0xF6F1E7,
                receivedInk: 0x2B241B,
                sentMeta: UIColor(rgb: 0x48603A).withAlphaComponent(0.68),
                receivedMeta: UIColor(rgb: 0x746048).withAlphaComponent(0.64),
                glassSent: UIColor(rgb: 0x487035).withAlphaComponent(0.24),
                glassReceived: UIColor(rgb: 0x9C8668).withAlphaComponent(0.24)
            ),
            // 冰川雾蓝
            ChaigramBubble(
                index: 648,
                accent: 0x3A6EA5,
                sent: 0x3A6EA5,
                sentInk: 0xFFFFFF,
                received: 0xF7F4EE,
                receivedInk: 0x162436,
                sentMeta: UIColor(rgb: 0xFFFFFF).withAlphaComponent(0.8),
                receivedMeta: UIColor(rgb: 0x3D5875).withAlphaComponent(0.64),
                glassSent: .clear,
                glassReceived: UIColor(rgb: 0x4E749C).withAlphaComponent(0.3)
            ),
            // 青提浅草
            ChaigramBubble(
                index: 649,
                accent: 0x1D732C,
                sent: 0xC2EEA9,
                sentInk: 0x102913,
                received: 0xFCFBF2,
                receivedInk: 0x192919,
                sentMeta: UIColor(rgb: 0x265E2E).withAlphaComponent(0.7),
                receivedMeta: UIColor(rgb: 0x386B3F).withAlphaComponent(0.64),
                glassSent: UIColor(rgb: 0x1D732C).withAlphaComponent(0.24),
                glassReceived: UIColor(rgb: 0x4EA358).withAlphaComponent(0.34)
            ),
            // 丁香雾紫
            ChaigramBubble(
                index: 650,
                accent: 0x5239B8,
                sent: 0xD9CCFF,
                sentInk: 0x1F163E,
                received: 0xFFF7FB,
                receivedInk: 0x281B38,
                sentMeta: UIColor(rgb: 0x4F3D8F).withAlphaComponent(0.7),
                receivedMeta: UIColor(rgb: 0x624C8F).withAlphaComponent(0.64),
                glassSent: UIColor(rgb: 0x5239B8).withAlphaComponent(0.24),
                glassReceived: UIColor(rgb: 0x8F73EB).withAlphaComponent(0.34)
            ),
            // 极简素墨
            ChaigramBubble(
                index: 651,
                accent: 0x1E2631,
                sent: 0x1E2631,
                sentInk: 0xFFFFFF,
                received: 0xF6F5F3,
                receivedInk: 0x141920,
                sentMeta: UIColor(rgb: 0xFFFFFF).withAlphaComponent(0.76),
                receivedMeta: UIColor(rgb: 0x3D4856).withAlphaComponent(0.64),
                glassSent: .clear,
                glassReceived: UIColor(rgb: 0x1E2631).withAlphaComponent(0.26)
            )
        ]
    }

    func applying(to theme: PresentationTheme, surface: ChaigramBubbleSurface, dark: Bool, edit: [UInt32]?) -> PresentationTheme {
        let colors = edit ?? [sent, sentInk, received, receivedInk]
        let sentStroke: UIColor
        let receivedStroke: UIColor
        switch (surface, dark) {
        case (.skyComic, false):
            sentStroke = UIColor(rgb: 0x142235).withAlphaComponent(0.22)
            receivedStroke = UIColor(rgb: 0x142235).withAlphaComponent(0.15)
        case (.skyComic, true):
            sentStroke = UIColor(rgb: 0x78CCFF).withAlphaComponent(0.34)
            receivedStroke = UIColor(rgb: 0xDCEBFF).withAlphaComponent(0.22)
        case (.popSticker, false):
            sentStroke = UIColor(rgb: 0x142235)
            receivedStroke = UIColor(rgb: 0x142235)
        case (.popSticker, true):
            sentStroke = UIColor(rgb: 0x91D6FF).withAlphaComponent(0.62)
            receivedStroke = UIColor(rgb: 0xDCEBFF).withAlphaComponent(0.44)
        case (.liquidGlass, _):
            sentStroke = self.glassSent
            receivedStroke = self.glassReceived
        }
        func recolor(_ side: PresentationThemePartedColors, fill: UInt32, ink: UInt32, meta: UIColor, stroke: UIColor) -> PresentationThemePartedColors {
            let colors = [UIColor(rgb: fill)]
            let bubble = side.bubble.withUpdated(
                withWallpaper: side.bubble.withWallpaper.withUpdated(fill: colors, stroke: stroke),
                withoutWallpaper: side.bubble.withoutWallpaper.withUpdated(fill: colors, stroke: stroke)
            )
            return side.withUpdated(bubble: bubble, primaryTextColor: UIColor(rgb: ink), secondaryTextColor: meta)
        }
        let message = theme.chat.message
        let updated = message.withUpdated(
            incoming: recolor(message.incoming, fill: colors[2], ink: colors[3], meta: edit == nil ? self.receivedMeta : UIColor(rgb: colors[3]).withAlphaComponent(0.78), stroke: receivedStroke),
            outgoing: recolor(message.outgoing, fill: colors[0], ink: colors[1], meta: edit == nil ? self.sentMeta : UIColor(rgb: colors[1]).withAlphaComponent(0.78), stroke: sentStroke)
        )
        return theme.withUpdated(chat: theme.chat.withUpdated(message: updated))
    }
}

public func chaigramBubblePresets(dark: Bool, surface: ChaigramBubbleSurface = .skyComic) -> [PresentationThemeAccentColor] {
    return ChaigramBubble.palette(dark: dark).map { value in
        PresentationThemeAccentColor(index: value.index, baseColor: .preset, accentColor: value.accent, bubbleColors: Array(repeating: value.sent, count: surface.rawValue), wallpaper: nil)
    }
}

public func chaigramDefaultColors(for color: PresentationThemeAccentColor, dark: Bool) -> [UInt32]? {
    guard ChaigramBubbleSurface.selected(color, dark: dark) != nil,
          let v = ChaigramBubble.palette(dark: dark).first(where: { $0.index == color.index }) else { return nil }
    return [v.sent, v.sentInk, v.received, v.receivedInk]
}
