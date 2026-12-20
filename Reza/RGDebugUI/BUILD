load("@build_bazel_rules_swift//swift:swift.bzl", "swift_library")

swift_library(
    name = "RGDebugUI",
    module_name = "RGDebugUI",
    srcs = glob([
        "Sources/**/*.swift",
    ]),
    copts = [
        "-warnings-as-errors",
    ],
    deps = [
        "//Reza/RGAppGroupIdentifier:RGAppGroupIdentifier",
        "//Reza/RGItemListUI:RGItemListUI",
        "//Reza/RGLogging:RGLogging",
        "//Reza/RGSimpleSettings:RGSimpleSettings",
        "//Reza/RGStrings:RGStrings",
        "//Reza/RGSwiftUI:RGSwiftUI",
        "//submodules/TelegramUIPreferences:TelegramUIPreferences",
        "//submodules/LegacyUI:LegacyUI",
        "//submodules/SSignalKit/SwiftSignalKit:SwiftSignalKit",
        "//submodules/Postbox:Postbox",
        "//submodules/Display:Display",
        "//submodules/TelegramCore:TelegramCore",
        "//submodules/TelegramPresentationData:TelegramPresentationData",
        "//submodules/ItemListUI:ItemListUI",
        "//submodules/PresentationDataUtils:PresentationDataUtils",
        "//submodules/OverlayStatusController:OverlayStatusController",
        "//submodules/AccountContext:AccountContext",
        "//submodules/UndoUI:UndoUI"
    ],
    visibility = [
        "//visibility:public",
    ],
)
