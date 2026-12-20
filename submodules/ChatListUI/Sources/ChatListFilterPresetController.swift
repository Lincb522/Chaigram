import Foundation
import RGSimpleSettings
import RGGTranslate
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import PresentationDataUtils
import ItemListUI
import AccountContext
import TelegramUIPreferences
import ItemListPeerItem
import ItemListPeerActionItem
import AvatarNode
import ChatListFilterSettingsHeaderItem
import PremiumUI
import InviteLinksUI
import QrCodeUI
import ContextUI
import AsyncDisplayKit
import UndoUI
import PeerNameColorItem
import EntityKeyboard
import ListComposePollOptionComponent
import ChatEntityKeyboardInputNode
import ComponentFlow
import ChatPresentationInterfaceState
import ComponentDisplayAdapters

private enum FilterSection: Int32, Hashable {
    case include
    case exclude
}

private final class ChatListFilterPresetControllerArguments {
    var classifySelection: (() -> Void)?
    let chaigramTask = MetaDisposable()

    deinit {
        chaigramTask.dispose()
    }

    let context: AccountContext
    let updateState: ((ChatListFilterPresetControllerState) -> ChatListFilterPresetControllerState) -> Void
    let updateName: (ChatFolderTitle) -> Void
    let toggleNameInputMode: () -> Void
    let toggleNameAnimations: () -> Void
    let openAddIncludePeer: () -> Void
    let openAddExcludePeer: () -> Void
    let deleteIncludePeer: (EnginePeer.Id) -> Void
    let deleteExcludePeer: (EnginePeer.Id) -> Void
    let setItemIdWithRevealedOptions: (ChatListFilterRevealedItemId?, ChatListFilterRevealedItemId?) -> Void
    let deleteIncludeCategory: (ChatListFilterIncludeCategory) -> Void
    let deleteExcludeCategory: (ChatListFilterExcludeCategory) -> Void
    let clearFocus: () -> Void
    let focusOnName: () -> Void
    let expandSection: (FilterSection) -> Void
    let createLink: () -> Void
    let openLink: (ExportedChatFolderLink) -> Void
    let removeLink: (ExportedChatFolderLink) -> Void
    let linkContextAction: (ExportedChatFolderLink?, ASDisplayNode, ContextGesture?) -> Void
    let peerContextAction: (EnginePeer, ASDisplayNode, ContextGesture?, CGPoint?) -> Void
    let updateTagColor: (PeerNameColor?) -> Void
    let openTagColorPremium: () -> Void
    
    init(
        context: AccountContext,
        updateState: @escaping ((ChatListFilterPresetControllerState) -> ChatListFilterPresetControllerState) -> Void,
        updateName: @escaping (ChatFolderTitle) -> Void,
        toggleNameInputMode: @escaping () -> Void,
        toggleNameAnimations: @escaping () -> Void,
        openAddIncludePeer: @escaping () -> Void,
        openAddExcludePeer: @escaping () -> Void,
        deleteIncludePeer: @escaping (EnginePeer.Id) -> Void,
        deleteExcludePeer: @escaping (EnginePeer.Id) -> Void,
        setItemIdWithRevealedOptions: @escaping (ChatListFilterRevealedItemId?, ChatListFilterRevealedItemId?) -> Void,
        deleteIncludeCategory: @escaping (ChatListFilterIncludeCategory) -> Void,
        deleteExcludeCategory: @escaping (ChatListFilterExcludeCategory) -> Void,
        clearFocus: @escaping () -> Void,
        focusOnName: @escaping () -> Void,
        expandSection: @escaping (FilterSection) -> Void,
        createLink: @escaping () -> Void,
        openLink: @escaping (ExportedChatFolderLink) -> Void,
        removeLink: @escaping (ExportedChatFolderLink) -> Void,
        linkContextAction: @escaping (ExportedChatFolderLink?, ASDisplayNode, ContextGesture?) -> Void,
        peerContextAction: @escaping (EnginePeer, ASDisplayNode, ContextGesture?, CGPoint?) -> Void,
        updateTagColor: @escaping (PeerNameColor?) -> Void,
        openTagColorPremium: @escaping () -> Void
    ) {
        self.context = context
        self.updateState = updateState
        self.updateName = updateName
        self.toggleNameInputMode = toggleNameInputMode
        self.toggleNameAnimations = toggleNameAnimations
        self.openAddIncludePeer = openAddIncludePeer
        self.openAddExcludePeer = openAddExcludePeer
        self.deleteIncludePeer = deleteIncludePeer
        self.deleteExcludePeer = deleteExcludePeer
        self.setItemIdWithRevealedOptions = setItemIdWithRevealedOptions
        self.deleteIncludeCategory = deleteIncludeCategory
        self.deleteExcludeCategory = deleteExcludeCategory
        self.clearFocus = clearFocus
        self.focusOnName = focusOnName
        self.expandSection = expandSection
        self.createLink = createLink
        self.openLink = openLink
        self.removeLink = removeLink
        self.linkContextAction = linkContextAction
        self.peerContextAction = peerContextAction
        self.updateTagColor = updateTagColor
        self.openTagColorPremium = openTagColorPremium
    }
}

private enum ChatListFilterPresetControllerSection: Int32 {
    case screenHeader
    case name
    case includePeers
    case excludePeers
    case inviteLinks
    case tagColor
}

private enum ChatListFilterPresetEntryStableId: Hashable {
    case index(Int)
    case peer(EnginePeer.Id)
    case includePeerInfo
    case excludePeerInfo
    case includeCategory(ChatListFilterIncludeCategory)
    case excludeCategory(ChatListFilterExcludeCategory)
    case includeExpand
    case excludeExpand
    case inviteLink(String)
    case tagColorHeader
    case tagColor
    case tagColorFooter
}

private struct ChatListFilterPresetEntrySortId: Comparable {
    var section: Int
    var index: Int
    
    static func <(lhs: ChatListFilterPresetEntrySortId, rhs: ChatListFilterPresetEntrySortId) -> Bool {
        if lhs.section != rhs.section {
            return lhs.section < rhs.section
        }
        return lhs.index < rhs.index
    }
}

private enum ChatListFilterIncludeCategory: Int32, CaseIterable {
    case contacts
    case nonContacts
    case groups
    case channels
    case bots
    
    var category: ChatListFilterPeerCategories {
        switch self {
        case .contacts:
            return .contacts
        case .nonContacts:
            return .nonContacts
        case .groups:
            return .groups
        case .channels:
            return .channels
        case .bots:
            return .bots
        }
    }
    
    func title(strings: PresentationStrings) -> String {
        switch self {
        case .contacts:
            return strings.ChatListFolder_CategoryContacts
        case .nonContacts:
            return strings.ChatListFolder_CategoryNonContacts
        case .groups:
            return strings.ChatListFolder_CategoryGroups
        case .channels:
            return strings.ChatListFolder_CategoryChannels
        case .bots:
            return strings.ChatListFolder_CategoryBots
        }
    }
}

private enum ChatListFilterExcludeCategory: Int32, CaseIterable {
    case muted
    case read
    case archived
    
    func title(strings: PresentationStrings) -> String {
        switch self {
        case .muted:
            return strings.ChatListFolder_CategoryMuted
        case .read:
            return strings.ChatListFolder_CategoryRead
        case .archived:
            return strings.ChatListFolder_CategoryArchived
        }
    }
}

private extension ChatListFilterCategoryIcon {
    init(category: ChatListFilterIncludeCategory) {
        switch category {
        case .contacts:
            self = .contacts
        case .nonContacts:
            self = .nonContacts
        case .groups:
            self = .groups
        case .channels:
            self = .channels
        case .bots:
            self = .bots
        }
    }
    
    init(category: ChatListFilterExcludeCategory) {
        switch category {
        case .muted:
            self = .muted
        case .read:
            self = .read
        case .archived:
            self = .archived
        }
    }
}

private enum ChatListFilterRevealedItemId: Equatable {
    case peer(EnginePeer.Id)
    case includeCategory(ChatListFilterIncludeCategory)
    case excludeCategory(ChatListFilterExcludeCategory)
}

private enum ChatListFilterPresetEntry: ItemListNodeEntry {
    case screenHeader
    case nameHeader(title: String, enableAnimations: Bool?)
    case name(placeholder: String, value: NSAttributedString, inputMode: ListComposePollOptionComponent.InputMode?, enableAnimations: Bool)
    case includePeersHeader(String)
    case addIncludePeer(title: String)
    case classifySelected
    case chaigramScan(String, Bool)
    case chaigramSuggestion(Int, ChaigramSuggestion)
    case includeCategory(index: Int, category: ChatListFilterIncludeCategory, title: String, isRevealed: Bool)
    case includePeer(index: Int, peer: EngineRenderedPeer, isRevealed: Bool)
    case includePeerInfo(String)
    case excludePeersHeader(String)
    case addExcludePeer(title: String)
    case excludeCategory(index: Int, category: ChatListFilterExcludeCategory, title: String, isRevealed: Bool)
    case excludePeer(index: Int, peer: EngineRenderedPeer, isRevealed: Bool)
    case excludePeerInfo(String)
    case includeExpand(String)
    case excludeExpand(String)
    case inviteLinkHeader(hasLinks: Bool)
    case inviteLinkCreate(hasLinks: Bool)
    case inviteLink(Int, ExportedChatFolderLink)
    case inviteLinkInfo(text: String)
    case tagColorHeader(name: ChatFolderTitle, color: PeerNameColors.Colors?, isPremium: Bool)
    case tagColor(colors: PeerNameColors, currentColor: PeerNameColor?, isPremium: Bool)
    case tagColorFooter
    
    var section: ItemListSectionId {
        switch self {
        case .screenHeader:
            return ChatListFilterPresetControllerSection.screenHeader.rawValue
        case .nameHeader, .name:
            return ChatListFilterPresetControllerSection.name.rawValue
        case .includePeersHeader, .classifySelected, .chaigramScan, .chaigramSuggestion, .addIncludePeer, .includeCategory, .includePeer, .includePeerInfo, .includeExpand:
            return ChatListFilterPresetControllerSection.includePeers.rawValue
        case .excludePeersHeader, .addExcludePeer, .excludeCategory, .excludePeer, .excludePeerInfo, .excludeExpand:
            return ChatListFilterPresetControllerSection.excludePeers.rawValue
        case .inviteLinkHeader, .inviteLinkCreate, .inviteLink, .inviteLinkInfo:
            return ChatListFilterPresetControllerSection.inviteLinks.rawValue
        case .tagColorHeader, .tagColor, .tagColorFooter:
            return ChatListFilterPresetControllerSection.tagColor.rawValue
        }
    }
    
    var stableId: ChatListFilterPresetEntryStableId {
        switch self {
        case .screenHeader:
            return .index(0)
        case .nameHeader:
            return .index(1)
        case .name:
            return .index(2)
        case .includePeersHeader:
            return .index(3)
        case .addIncludePeer:
            return .index(4)
        case .classifySelected:
            return .index(99)
        case .chaigramScan:
            return .index(100)
        case let .chaigramSuggestion(index, _):
            return .index(101 + index)
        case let .includeCategory(_, category, _, _):
            return .includeCategory(category)
        case .includeExpand:
            return .index(5)
        case .includePeerInfo:
            return .index(6)
        case .excludePeersHeader:
            return .index(7)
        case .addExcludePeer:
            return .index(8)
        case let .excludeCategory(_, category, _, _):
            return .excludeCategory(category)
        case .excludeExpand:
            return .index(9)
        case .excludePeerInfo:
            return .index(10)
        case let .includePeer(_, peer, _):
            return .peer(peer.peerId)
        case let .excludePeer(_, peer, _):
            return .peer(peer.peerId)
        case .inviteLinkHeader:
            return .index(11)
        case .inviteLinkCreate:
            return .index(12)
        case let .inviteLink(_, link):
            return .inviteLink(link.link)
        case .inviteLinkInfo:
            return .index(13)
        case .tagColorHeader:
            return .index(14)
        case .tagColor:
            return .index(15)
        case .tagColorFooter:
            return .index(16)
        }
    }
    
    private var sortIndex: ChatListFilterPresetEntrySortId {
        switch self {
        case .screenHeader:
            return ChatListFilterPresetEntrySortId(section: 0, index: 0)
        case .nameHeader:
            return ChatListFilterPresetEntrySortId(section: 1, index: 0)
        case .name:
            return ChatListFilterPresetEntrySortId(section: 1, index: 1)
        case .includePeersHeader:
            return ChatListFilterPresetEntrySortId(section: 2, index: 0)
        case .addIncludePeer:
            return ChatListFilterPresetEntrySortId(section: 2, index: 1)
        case .classifySelected, .chaigramScan:
            return ChatListFilterPresetEntrySortId(section: 2, index: 2)
        case let .chaigramSuggestion(index, _):
            return ChatListFilterPresetEntrySortId(section: 2, index: 3 + index)
        case let .includeCategory(index, _, _, _):
            return ChatListFilterPresetEntrySortId(section: 2, index: 3 + ChaigramPurpose.allCases.count + index)
        case let .includePeer(index, _, _):
            return ChatListFilterPresetEntrySortId(section: 3, index: index)
        case .includeExpand:
            return ChatListFilterPresetEntrySortId(section: 4, index: 0)
        case .includePeerInfo:
            return ChatListFilterPresetEntrySortId(section: 5, index: 0)
        case .excludePeersHeader:
            return ChatListFilterPresetEntrySortId(section: 6, index: 0)
        case .addExcludePeer:
            return ChatListFilterPresetEntrySortId(section: 6, index: 1)
        case let .excludeCategory(index, _, _, _):
            return ChatListFilterPresetEntrySortId(section: 6, index: 2 + index)
        case let .excludePeer(index, _, _):
            return ChatListFilterPresetEntrySortId(section: 7, index: index)
        case .excludeExpand:
            return ChatListFilterPresetEntrySortId(section: 8, index: 0)
        case .excludePeerInfo:
            return ChatListFilterPresetEntrySortId(section: 9, index: 0)
        case .tagColorHeader:
            return ChatListFilterPresetEntrySortId(section: 10, index: 0)
        case .tagColor:
            return ChatListFilterPresetEntrySortId(section: 10, index: 1)
        case .tagColorFooter:
            return ChatListFilterPresetEntrySortId(section: 10, index: 2)
        case .inviteLinkHeader:
            return ChatListFilterPresetEntrySortId(section: 11, index: 0)
        case .inviteLinkCreate:
            return ChatListFilterPresetEntrySortId(section: 11, index: 1)
        case let .inviteLink(index, _):
            return ChatListFilterPresetEntrySortId(section: 12, index: index)
        case .inviteLinkInfo:
            return ChatListFilterPresetEntrySortId(section: 13, index: 0)
        }
    }
    
    static func <(lhs: ChatListFilterPresetEntry, rhs: ChatListFilterPresetEntry) -> Bool {
        return lhs.sortIndex < rhs.sortIndex
    }
    
    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! ChatListFilterPresetControllerArguments
        switch self {
        case .screenHeader:
            return ChatListFilterSettingsHeaderItem(context: arguments.context, theme: presentationData.theme, text: "", animation: .newFolder, sectionId: self.section)
        case let .nameHeader(title, enableAnimations):
            var actionText: String?
            if let enableAnimations {
                actionText = enableAnimations ? presentationData.strings.ChatListFilter_NameDisableAnimations : presentationData.strings.ChatListFilter_NameEnableAnimations
            }
            return ItemListSectionHeaderItem(presentationData: presentationData, text: title, actionText: actionText, action: {
                arguments.toggleNameAnimations()
            }, sectionId: self.section)
        case let .name(placeholder, value, inputMode, enableAnimations):
            return ItemListFilterTitleInputItem(
                context: arguments.context,
                presentationData: presentationData,
                systemStyle: .glass,
                text: value,
                enableAnimations: enableAnimations,
                placeholder: placeholder,
                maxLength: 12,
                inputMode: inputMode,
                sectionId: self.section,
                textUpdated: { value in
                    arguments.updateName(ChatFolderTitle(attributedString: value, enableAnimations: true))
                },
                toggleInputMode: {
                    arguments.toggleNameInputMode()
                }
            )
        case .includePeersHeader(let text), .excludePeersHeader(let text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case .includePeerInfo(let text), .excludePeerInfo(let text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case .classifySelected:
            return ItemListPeerActionItem(presentationData: presentationData, systemStyle: .glass, icon: nil, title: "AI 归类已选群组和频道", sectionId: self.section, height: .generic, editing: false, action: {
                arguments.classifySelection?()
            })
        case let .chaigramScan(label, loading):
            return ItemListPeerActionItem(presentationData: presentationData, systemStyle: .glass, icon: nil, title: label, sectionId: self.section, height: .generic, editing: false, action: {
                guard !loading else { return }
                arguments.clearFocus()
                arguments.updateState { state in
                    var copy = state
                    copy.chaigramLoading = true
                    copy.chaigramSuggestions = nil
                    return copy
                }
                arguments.chaigramTask.set((chaigramSuggestFolders(arguments.context)
                |> deliverOnMainQueue).start(next: { [weak arguments] results in
                    arguments?.updateState { state in
                        var copy = state
                        copy.chaigramLoading = false
                        copy.chaigramSuggestions = state.chaigramEligible ? results : nil
                        return copy
                    }
                }))
            })
        case let .chaigramSuggestion(_, suggestion):
            let countText = suggestion.total == suggestion.ids.count ? String(suggestion.total) : "\(suggestion.ids.count)/\(suggestion.total)"
            return ItemListPeerActionItem(presentationData: presentationData, systemStyle: .glass, icon: nil, title: suggestion.title + " · " + countText, sectionId: self.section, height: .generic, editing: false, action: {
                arguments.updateState { state in
                    guard state.chaigramEligible, state.chaigramSuggestions?.contains(suggestion) == true else { return state }
                    var copy = state
                    if copy.name.text.isEmpty {
                        copy.name = ChatFolderTitle(text: suggestion.title, entities: [], enableAnimations: true)
                    }
                    copy.changedName = true
                    copy.additionallyIncludePeers = suggestion.ids
                    copy.chaigramSuggestions = nil
                    return copy
                }
            })
        case let .addIncludePeer(title):
            return ItemListPeerActionItem(presentationData: presentationData, systemStyle: .glass, icon: PresentationResourcesItemList.plusIconImage(presentationData.theme), title: title, alwaysPlain: false, sectionId: self.section, height: .peerList, editing: false, action: {
                arguments.openAddIncludePeer()
            })
        case let .includeCategory(_, category, title, isRevealed):
            return ChatListFilterPresetCategoryItem(
                presentationData: presentationData,
                systemStyle: .glass,
                title: title,
                icon: ChatListFilterCategoryIcon(category: category),
                isRevealed: isRevealed,
                sectionId: self.section,
                updatedRevealedOptions: { reveal in
                    if reveal {
                        arguments.setItemIdWithRevealedOptions(.includeCategory(category), nil)
                    } else {
                        arguments.setItemIdWithRevealedOptions(nil, .includeCategory(category))
                    }
                },
                remove: {
                    arguments.deleteIncludeCategory(category)
                }
            )
        case let .addExcludePeer(title):
            return ItemListPeerActionItem(presentationData: presentationData, systemStyle: .glass, icon: PresentationResourcesItemList.plusIconImage(presentationData.theme), title: title, alwaysPlain: false, sectionId: self.section, height: .peerList, editing: false, action: {
                arguments.openAddExcludePeer()
            })
        case let .excludeCategory(_, category, title, isRevealed):
            return ChatListFilterPresetCategoryItem(
                presentationData: presentationData,
                systemStyle: .glass,
                title: title,
                icon: ChatListFilterCategoryIcon(category: category),
                isRevealed: isRevealed,
                sectionId: self.section,
                updatedRevealedOptions: { reveal in
                    if reveal {
                        arguments.setItemIdWithRevealedOptions(.excludeCategory(category), nil)
                    } else {
                        arguments.setItemIdWithRevealedOptions(nil, .excludeCategory(category))
                    }
                },
                remove: {
                    arguments.deleteExcludeCategory(category)
                }
            )
        case let .includePeer(_, peer, isRevealed):
            return ItemListPeerItem(presentationData: presentationData, systemStyle: .glass, dateTimeFormat: PresentationDateTimeFormat(), nameDisplayOrder: .firstLast, context: arguments.context, peer: peer.chatMainPeer!, height: .peerList, aliasHandling: .threatSelfAsSaved, presence: nil, text: .none, label: .none, editing: ItemListPeerItemEditing(editable: true, editing: false, revealed: isRevealed), revealOptions: ItemListPeerItemRevealOptions(options: [ItemListPeerItemRevealOption(type: .destructive, title: presentationData.strings.Common_Delete, action: {
                arguments.deleteIncludePeer(peer.peerId)
            })]), switchValue: nil, enabled: true, selectable: false, sectionId: self.section, action: nil, setPeerIdWithRevealedOptions: { lhs, rhs in
                arguments.setItemIdWithRevealedOptions(lhs.flatMap { .peer($0) }, rhs.flatMap { .peer($0) })
            }, removePeer: { id in
                arguments.deleteIncludePeer(id)
            }, contextAction: { sourceNode, gesture in
                guard let peer = peer.peer else {
                    gesture?.cancel()
                    return
                }
                arguments.peerContextAction(peer, sourceNode, gesture, nil)
            })
        case let .excludePeer(_, peer, isRevealed):
            return ItemListPeerItem(presentationData: presentationData, systemStyle: .glass, dateTimeFormat: PresentationDateTimeFormat(), nameDisplayOrder: .firstLast, context: arguments.context, peer: peer.chatMainPeer!, height: .peerList, aliasHandling: .threatSelfAsSaved, presence: nil, text: .none, label: .none, editing: ItemListPeerItemEditing(editable: true, editing: false, revealed: isRevealed), revealOptions: ItemListPeerItemRevealOptions(options: [ItemListPeerItemRevealOption(type: .destructive, title: presentationData.strings.Common_Delete, action: {
                arguments.deleteExcludePeer(peer.peerId)
            })]), switchValue: nil, enabled: true, selectable: false, sectionId: self.section, action: nil, setPeerIdWithRevealedOptions: { lhs, rhs in
                arguments.setItemIdWithRevealedOptions(lhs.flatMap { .peer($0) }, rhs.flatMap { .peer($0) })
            }, removePeer: { id in
                arguments.deleteExcludePeer(id)
            }, contextAction: { sourceNode, gesture in
                guard let peer = peer.peer else {
                    gesture?.cancel()
                    return
                }
                arguments.peerContextAction(peer, sourceNode, gesture, nil)
            })
        case let .includeExpand(text):
            return ItemListPeerActionItem(presentationData: presentationData, systemStyle: .glass, icon: PresentationResourcesItemList.downArrowImage(presentationData.theme), title: text, sectionId: self.section, editing: false, action: {
                arguments.expandSection(.include)
            })
        case let .excludeExpand(text):
            return ItemListPeerActionItem(presentationData: presentationData, systemStyle: .glass, icon: PresentationResourcesItemList.downArrowImage(presentationData.theme), title: text, sectionId: self.section, editing: false, action: {
                arguments.expandSection(.exclude)
            })
        case let .tagColorHeader(name, color, isPremium):
            var badge: ChatFolderTitle?
            var badgeStyle: ChatListFilterTagSectionHeaderItem.BadgeStyle?
            var accessoryText: ItemListSectionHeaderAccessoryText?
            if isPremium {
                if let color {
                    badge = ChatFolderTitle(text: name.text.uppercased(), entities: name.entities, enableAnimations: name.enableAnimations)
                    badgeStyle = ChatListFilterTagSectionHeaderItem.BadgeStyle(
                        background: color.main.withMultipliedAlpha(0.1),
                        foreground: color.main
                    )
                } else {
                    accessoryText = ItemListSectionHeaderAccessoryText(value: presentationData.strings.ChatListFilter_TagLabelNoTag, color: .generic)
                }
            } else if color != nil {
                accessoryText = ItemListSectionHeaderAccessoryText(value: presentationData.strings.ChatListFilter_TagLabelPremiumExpired, color: .generic)
            }
            return ChatListFilterTagSectionHeaderItem(context: arguments.context, presentationData: presentationData, text: presentationData.strings.ChatListFilter_TagSectionTitle, badge: badge, badgeStyle: badgeStyle, accessoryText: accessoryText, sectionId: self.section)
        case let .tagColor(colors, color, isPremium):
            return PeerNameColorItem(
                theme: presentationData.theme,
                systemStyle: .glass,
                colors: colors,
                mode: .folderTag,
                displayEmptyColor: true,
                currentColor: isPremium ? color : nil,
                isLocked: !isPremium,
                updated: { color in
                    if isPremium {
                        arguments.updateTagColor(color)
                    } else {
                        arguments.openTagColorPremium()
                    }
                },
                sectionId: self.section,
                strings: presentationData.strings
            )
        case .tagColorFooter:
            return ItemListTextItem(presentationData: presentationData, text: .plain(presentationData.strings.ChatListFilter_TagSectionFooter), sectionId: self.section)
        case .inviteLinkHeader:
            return ItemListSectionHeaderItem(presentationData: presentationData, text: presentationData.strings.ChatListFilter_SectionShare, badge: nil, sectionId: self.section)
        case let .inviteLinkCreate(hasLinks):
            return ItemListPeerActionItem(presentationData: presentationData, systemStyle: .glass, icon: PresentationResourcesItemList.linkIcon(presentationData.theme), title: hasLinks ? presentationData.strings.ChatListFilter_CreateLink : presentationData.strings.ChatListFilter_CreateLinkNew, sectionId: self.section, editing: false, action: {
                arguments.createLink()
            })
        case let .inviteLink(_, link):
            return ItemListFolderInviteLinkListItem(presentationData: presentationData, systemStyle: .glass, invite: link, share: false, sectionId: self.section, style: .blocks, tapAction: { invite in
                arguments.openLink(invite)
            }, removeAction: { invite in
                arguments.removeLink(invite)
            }, contextAction: { link, node, gesture in
                arguments.linkContextAction(link, node, gesture)
            })
        case let .inviteLinkInfo(text):
            return ItemListTextItem(presentationData: presentationData, text: .markdown(text), sectionId: self.section)
        }
    }
}

private struct ChatListFilterPresetControllerState: Equatable {
    var chaigramLoading = false
    var chaigramSuggestions: [ChaigramSuggestion]? = nil
    var chaigramEligible: Bool {
        return !self.isExisting && self.includeCategories.isEmpty &&
            self.additionallyIncludePeers.isEmpty && self.additionallyExcludePeers.isEmpty &&
            !self.excludeRead && !self.excludeMuted && !self.excludeArchived
    }

    var isExisting: Bool
    var name: ChatFolderTitle
    var changedName: Bool
    var nameInputMode: ListComposePollOptionComponent.InputMode = .keyboard
    var color: PeerNameColor?
    var colorUpdated: Bool = false
    var includeCategories: ChatListFilterPeerCategories
    var excludeMuted: Bool
    var excludeRead: Bool
    var excludeArchived: Bool
    var additionallyIncludePeers: [EnginePeer.Id]
    var additionallyExcludePeers: [EnginePeer.Id]
    
    var revealedItemId: ChatListFilterRevealedItemId?
    var expandedSections: Set<FilterSection>
    
    var isComplete: Bool {
        if self.name.text.isEmpty {
            return false
        }
        
        if self.isExisting {
            return true
        }
        
        let defaultCategories: ChatListFilterPeerCategories = .all
        let defaultExcludeArchived = true
        let defaultExcludeMuted = false
        let defaultExcludeRead = false
        
        if self.includeCategories == defaultCategories &&
           self.excludeArchived == defaultExcludeArchived &&
           self.excludeMuted == defaultExcludeMuted &&
           self.excludeRead == defaultExcludeRead {
           return false
        }
        
        if self.includeCategories.isEmpty && self.additionallyIncludePeers.isEmpty {
            return false
        }
        
        return true
    }
}

private func chatListFilterPresetControllerEntries(context: AccountContext, presentationData: PresentationData, isNewFilter: Bool, currentPreset: ChatListFilter?, state: ChatListFilterPresetControllerState, includePeers: [EngineRenderedPeer], excludePeers: [EngineRenderedPeer], isPremium: Bool, limit: Int32, inviteLinks: [ExportedChatFolderLink]?, hadLinks: Bool) -> [ChatListFilterPresetEntry] {
    var entries: [ChatListFilterPresetEntry] = []
    
    if isNewFilter {
        entries.append(.screenHeader)
    }
    
    entries.append(.nameHeader(title: presentationData.strings.ChatListFolder_NameSectionHeader, enableAnimations: state.name.entities.isEmpty ? nil : state.name.enableAnimations))
    entries.append(.name(placeholder: presentationData.strings.ChatListFolder_NamePlaceholder, value: state.name.rawAttributedString, inputMode: state.nameInputMode, enableAnimations: state.name.enableAnimations))
    
    entries.append(.includePeersHeader(presentationData.strings.ChatListFolder_IncludedSectionHeader))
    if includePeers.count < limit {
        entries.append(.addIncludePeer(title: presentationData.strings.ChatListFolder_AddChats))
    }
    
    if isNewFilter && !state.isExisting && (1...4).contains(state.additionallyIncludePeers.count) &&
        state.includeCategories.isEmpty && state.additionallyExcludePeers.isEmpty &&
        RGSimpleSettings.shared.messageSummaryEnabled && !RGSimpleSettings.shared.summaryLLMModel.isEmpty {
        entries.append(.classifySelected)
    }
    if isNewFilter && state.chaigramEligible {
        let label: String
        if state.chaigramLoading {
            label = "正在本机整理…"
        } else if let suggestions = state.chaigramSuggestions {
            label = suggestions.isEmpty ? "未找到群组或频道 · 重新整理" : "重新整理群组和频道"
        } else {
            label = "智能整理群组和频道"
        }
        entries.append(.chaigramScan(label, state.chaigramLoading))
        for (index, suggestion) in (state.chaigramSuggestions ?? []).enumerated() {
            entries.append(.chaigramSuggestion(index, suggestion))
        }
    }

    var includeCategoryIndex = 0
    for category in ChatListFilterIncludeCategory.allCases {
        if state.includeCategories.contains(category.category) {
            entries.append(.includeCategory(index: includeCategoryIndex, category: category, title: category.title(strings: presentationData.strings), isRevealed: state.revealedItemId == .includeCategory(category)))
        }
        includeCategoryIndex += 1
    }
    
    if !includePeers.isEmpty {
        var count = 0
        for peer in includePeers {
            entries.append(.includePeer(index: entries.count, peer: peer, isRevealed: state.revealedItemId == .peer(peer.peerId)))
            count += 1
            if includePeers.count >= 7 && count == 5 && !state.expandedSections.contains(.include) {
                break
            }
        }
        if count < includePeers.count {
            entries.append(.includeExpand(presentationData.strings.ChatListFilter_ShowMoreChats(Int32(includePeers.count - count))))
        }
    }
    
    entries.append(.includePeerInfo(presentationData.strings.ChatListFolder_IncludeSectionInfo))
    
    if let currentPreset, let data = currentPreset.data, data.isShared {
    } else {
        entries.append(.excludePeersHeader(presentationData.strings.ChatListFolder_ExcludedSectionHeader))
        entries.append(.addExcludePeer(title: presentationData.strings.ChatListFilter_ExcludeChatsAction))
        
        var excludeCategoryIndex = 0
        for category in ChatListFilterExcludeCategory.allCases {
            let isExcluded: Bool
            switch category {
            case .read:
                isExcluded = state.excludeRead
            case .muted:
                isExcluded = state.excludeMuted
            case .archived:
                isExcluded = state.excludeArchived
            }
            
            if isExcluded {
                entries.append(.excludeCategory(index: excludeCategoryIndex, category: category, title: category.title(strings: presentationData.strings), isRevealed: state.revealedItemId == .excludeCategory(category)))
            }
            excludeCategoryIndex += 1
        }
        
        if !excludePeers.isEmpty {
            var count = 0
            for peer in excludePeers {
                entries.append(.excludePeer(index: entries.count, peer: peer, isRevealed: state.revealedItemId == .peer(peer.peerId)))
                count += 1
                if excludePeers.count >= 7 && count == 5 && !state.expandedSections.contains(.exclude) {
                    break
                }
            }
            if count < excludePeers.count {
                entries.append(.excludeExpand(presentationData.strings.ChatListFilter_ShowMoreChats(Int32(excludePeers.count - count))))
            }
        }
        
        entries.append(.excludePeerInfo(presentationData.strings.ChatListFolder_ExcludeSectionInfo))
    }
    
    let tagColor: PeerNameColor?
    if state.colorUpdated {
        tagColor = state.color
    } else {
        tagColor = state.color ?? .blue
    }
    var resolvedColor: PeerNameColors.Colors?
    if let tagColor {
        resolvedColor = context.peerNameColors.getChatFolderTag(tagColor, dark: presentationData.theme.overallDarkAppearance)
    }
    
    entries.append(.tagColorHeader(name: state.name, color: resolvedColor, isPremium: isPremium))
    entries.append(.tagColor(colors: context.peerNameColors, currentColor: tagColor, isPremium: isPremium))
    entries.append(.tagColorFooter)
    
    var hasLinks = false
    if let inviteLinks, !inviteLinks.isEmpty {
        hasLinks = true
    }
    if let currentPreset, let data = currentPreset.data, data.hasSharedLinks {
        hasLinks = true
    }
    
    entries.append(.inviteLinkHeader(hasLinks: hasLinks || hadLinks))
    entries.append(.inviteLinkCreate(hasLinks: hasLinks))
    
    if let inviteLinks {
        var index = 0
        for link in inviteLinks {
            entries.append(.inviteLink(index, link))
            index += 1
        }
    }
    
    entries.append(.inviteLinkInfo(text: hasLinks ? presentationData.strings.ChatListFilter_LinkListInfo : presentationData.strings.ChatListFilter_LinkListInfoNew))
    
    return entries
}

private enum AdditionalCategoryId: Int {
    case contacts
    case nonContacts
    case groups
    case channels
    case bots
}

private enum AdditionalExcludeCategoryId: Int {
    case muted
    case read
    case archived
}

public func chatListFilterAddChatsController(context: AccountContext, filter: ChatListFilter, allFilters: [ChatListFilter], limit: Int32, premiumLimit: Int32, isPremium: Bool, presentUndo: @escaping (UndoOverlayContent) -> Void) -> ViewController {
    return internalChatListFilterAddChatsController(context: context, filter: filter, allFilters: allFilters, applyAutomatically: true, limit: limit, premiumLimit: premiumLimit, isPremium: isPremium, updated: { _ in }, presentUndo: presentUndo)
}
    
private func internalChatListFilterAddChatsController(context: AccountContext, filter: ChatListFilter, allFilters: [ChatListFilter], applyAutomatically: Bool, limit: Int32, premiumLimit: Int32, isPremium: Bool, updated: @escaping (ChatListFilter) -> Void, presentUndo: @escaping (UndoOverlayContent) -> Void) -> ViewController {
    guard case let .filter(_, _, _, filterData) = filter else {
        return ViewController(navigationBarPresentationData: nil)
    }
    
    let presentationData = context.sharedContext.currentPresentationData.with { $0 }
    var additionalCategories: [ChatListNodeAdditionalCategory] = []
    var selectedCategories = Set<Int>()
    let categoryMapping: [ChatListFilterPeerCategories: AdditionalCategoryId] = [
        .contacts: .contacts,
        .nonContacts: .nonContacts,
        .groups: .groups,
        .channels: .channels,
        .bots: .bots
    ]
    
    if let data = filter.data, data.isShared {
    } else {
        additionalCategories = [
            ChatListNodeAdditionalCategory(
                id: AdditionalCategoryId.contacts.rawValue,
                icon: generateAvatarImage(size: CGSize(width: 40.0, height: 40.0), icon: generateTintedImage(image: UIImage(bundleImageName: "Chat List/Filters/Contact"), color: .white), cornerRadius: 12.0, color: .blue),
                smallIcon: generateAvatarImage(size: CGSize(width: 22.0, height: 22.0), icon: generateTintedImage(image: UIImage(bundleImageName: "Chat List/Filters/Contact"), color: .white), iconScale: 0.6, cornerRadius: 6.0, circleCorners: true, color: .blue),
                title: presentationData.strings.ChatListFolder_CategoryContacts
            ),
            ChatListNodeAdditionalCategory(
                id: AdditionalCategoryId.nonContacts.rawValue,
                icon: generateAvatarImage(size: CGSize(width: 40.0, height: 40.0), icon: generateTintedImage(image: UIImage(bundleImageName: "Chat List/Filters/User"), color: .white), cornerRadius: 12.0, color: .yellow),
                smallIcon: generateAvatarImage(size: CGSize(width: 22.0, height: 22.0), icon: generateTintedImage(image: UIImage(bundleImageName: "Chat List/Filters/User"), color: .white), iconScale: 0.6, cornerRadius: 6.0, circleCorners: true, color: .yellow),
                title: presentationData.strings.ChatListFolder_CategoryNonContacts
            ),
            ChatListNodeAdditionalCategory(
                id: AdditionalCategoryId.groups.rawValue,
                icon: generateAvatarImage(size: CGSize(width: 40.0, height: 40.0), icon: generateTintedImage(image: UIImage(bundleImageName: "Chat List/Filters/Group"), color: .white), cornerRadius: 12.0, color: .green),
                smallIcon: generateAvatarImage(size: CGSize(width: 22.0, height: 22.0), icon: generateTintedImage(image: UIImage(bundleImageName: "Chat List/Filters/Group"), color: .white), iconScale: 0.6, cornerRadius: 6.0, circleCorners: true, color: .green),
                title: presentationData.strings.ChatListFolder_CategoryGroups
            ),
            ChatListNodeAdditionalCategory(
                id: AdditionalCategoryId.channels.rawValue,
                icon: generateAvatarImage(size: CGSize(width: 40.0, height: 40.0), icon: generateTintedImage(image: UIImage(bundleImageName: "Chat List/Filters/Channel"), color: .white), cornerRadius: 12.0, color: .red),
                smallIcon: generateAvatarImage(size: CGSize(width: 22.0, height: 22.0), icon: generateTintedImage(image: UIImage(bundleImageName: "Chat List/Filters/Channel"), color: .white), iconScale: 0.6, cornerRadius: 6.0, circleCorners: true, color: .red),
                title: presentationData.strings.ChatListFolder_CategoryChannels
            ),
            ChatListNodeAdditionalCategory(
                id: AdditionalCategoryId.bots.rawValue,
                icon: generateAvatarImage(size: CGSize(width: 40.0, height: 40.0), icon: generateTintedImage(image: UIImage(bundleImageName: "Chat List/Filters/Bot"), color: .white), cornerRadius: 12.0, color: .violet),
                smallIcon: generateAvatarImage(size: CGSize(width: 22.0, height: 22.0), icon: generateTintedImage(image: UIImage(bundleImageName: "Chat List/Filters/Bot"), color: .white), iconScale: 0.6, cornerRadius: 6.0, circleCorners: true, color: .violet),
                title: presentationData.strings.ChatListFolder_CategoryBots
            )
        ]
        
        for (category, id) in categoryMapping {
            if filterData.categories.contains(category) {
                selectedCategories.insert(id.rawValue)
            }
        }
    }
    
    var pushImpl: ((ViewController) -> Void)?
    
    let controller = context.sharedContext.makeContactMultiselectionController(ContactMultiselectionControllerParams(context: context, mode: .chatSelection(ContactMultiselectionControllerMode.ChatSelection(
        title: presentationData.strings.ChatListFolder_IncludeChatsTitle,
        searchPlaceholder: presentationData.strings.ChatListFilter_AddChatsSearchPlaceholder,
        selectedChats: Set(filterData.includePeers.peers),
        additionalCategories: ContactMultiselectionControllerAdditionalCategories(categories: additionalCategories, selectedCategories: selectedCategories),
        chatListFilters: allFilters
    )), filters: [], alwaysEnabled: true, limit: isPremium ? premiumLimit : limit, reachedLimit: { count in
        if count >= premiumLimit {
            let limitController = PremiumLimitScreen(context: context, subject: .chatsPerFolder, count: min(premiumLimit, count), action: {
                return true
            })
            pushImpl?(limitController)
            return
        } else if count >= limit && !isPremium {
            var replaceImpl: ((ViewController) -> Void)?
            let limitController = PremiumLimitScreen(context: context, subject: .chatsPerFolder, count: count, action: {
                let introController = PremiumIntroScreen(context: context, source: .chatsPerFolder)
                replaceImpl?(introController)
                return true
            })
            replaceImpl = { [weak limitController] c in
                limitController?.replace(with: c)
            }
            pushImpl?(limitController)
            
            return
        }
    }))
    controller.navigationPresentation = .modal
    
    pushImpl = { [weak controller] c in
        controller?.push(c)
    }
    
    let _ = (controller.result
    |> take(1)
    |> deliverOnMainQueue)
    .start(next: { [weak controller] result in
        guard case let .result(peerIds, additionalCategoryIds) = result else {
            controller?.dismiss()
            return
        }
                
        var includePeers: [EnginePeer.Id] = []
        for peerId in peerIds {
            switch peerId {
            case let .peer(id):
                includePeers.append(id)
            default:
                break
            }
        }
        includePeers.sort()
        
        if filter.id > 1, case let .filter(_, _, _, data) = filter, data.hasSharedLinks {
            let newPeers = includePeers.filter({ !(filter.data?.includePeers.peers.contains($0) ?? false) })
            var removedPeers: [EnginePeer.Id] = []
            if let data = filter.data {
                removedPeers = data.includePeers.peers.filter({ !includePeers.contains($0) })
            }
            if newPeers.count != 0 {
                let title: String = presentationData.strings.ChatListFilter_ToastChatsAddedTitle(Int32(newPeers.count))
                let text: String = presentationData.strings.ChatListFilter_ToastChatsAddedText
                
                presentUndo(.universal(animation: "anim_add_to_folder", scale: 0.1, colors: ["__allcolors__": UIColor.white], title: title, text: text, customUndoText: nil, timeout: nil))
            } else if removedPeers.count != 0 {
                let title: String = presentationData.strings.ChatListFilter_ToastChatsRemovedTitle(Int32(newPeers.count))
                let text: String = presentationData.strings.ChatListFilter_ToastChatsRemovedText
                
                presentUndo(.universal(animation: "anim_remove_from_folder", scale: 0.1, colors: ["__allcolors__": UIColor.white], title: title, text: text, customUndoText: nil, timeout: nil))
            }
        }
        
        var categories: ChatListFilterPeerCategories = []
        for id in additionalCategoryIds {
            if let index = categoryMapping.firstIndex(where: { $0.1.rawValue == id }) {
                categories.insert(categoryMapping[index].0)
            } else {
                assertionFailure()
            }
        }
        
        if applyAutomatically {
            let _ = (context.engine.peers.updateChatListFiltersInteractively { filters in
                var filters = filters
                for i in 0 ..< filters.count {
                    if filters[i].id == filter.id {
                        if case let .filter(id, title, emoticon, data) = filter {
                            var updatedData = data
                            updatedData.categories = categories
                            updatedData.includePeers.setPeers(includePeers)
                            updatedData.excludePeers = updatedData.excludePeers.filter { !updatedData.includePeers.peers.contains($0) }
                            filters[i] = .filter(id: id, title: title, emoticon: emoticon, data: updatedData)
                        }
                    }
                }
                return filters
            }
            |> deliverOnMainQueue).start(next: { _ in
                controller?.dismiss()
            })
        } else {
            var filter = filter
            if case let .filter(id, title, emoticon, data) = filter {
                var updatedData = data
                updatedData.categories = categories
                updatedData.includePeers.setPeers(includePeers)
                updatedData.excludePeers = updatedData.excludePeers.filter { !updatedData.includePeers.peers.contains($0) }
                filter = .filter(id: id, title: title, emoticon: emoticon, data: updatedData)
            }
            updated(filter)
            controller?.dismiss()
        }
    })
    return controller
}

private func internalChatListFilterExcludeChatsController(context: AccountContext, filter: ChatListFilter, allFilters: [ChatListFilter], applyAutomatically: Bool, updated: @escaping (ChatListFilter) -> Void) -> ViewController {
    guard case let .filter(_, _, _, filterData) = filter else {
        return ViewController(navigationBarPresentationData: nil)
    }
    let presentationData = context.sharedContext.currentPresentationData.with { $0 }
    let additionalCategories: [ChatListNodeAdditionalCategory] = [
        ChatListNodeAdditionalCategory(
            id: AdditionalExcludeCategoryId.muted.rawValue,
            icon: generateAvatarImage(size: CGSize(width: 40.0, height: 40.0), icon: generateTintedImage(image: UIImage(bundleImageName: "Chat List/Filters/Muted"), color: .white), cornerRadius: 12.0, color: .red),
            smallIcon: generateAvatarImage(size: CGSize(width: 40.0, height: 40.0), icon: generateTintedImage(image: UIImage(bundleImageName: "Chat List/Filters/Muted"), color: .white), iconScale: 0.6, cornerRadius: 6.0, circleCorners: true, color: .red),
            title: presentationData.strings.ChatListFolder_CategoryMuted
        ),
        ChatListNodeAdditionalCategory(
            id: AdditionalExcludeCategoryId.read.rawValue,
            icon: generateAvatarImage(size: CGSize(width: 40.0, height: 40.0), icon: generateTintedImage(image: UIImage(bundleImageName: "Chat List/Filters/Read"), color: .white), cornerRadius: 12.0, color: .blue),
            smallIcon: generateAvatarImage(size: CGSize(width: 40.0, height: 40.0), icon: generateTintedImage(image: UIImage(bundleImageName: "Chat List/Filters/Read"), color: .white), iconScale: 0.6, cornerRadius: 6.0, circleCorners: true, color: .blue),
            title: presentationData.strings.ChatListFolder_CategoryRead
        ),
        ChatListNodeAdditionalCategory(
            id: AdditionalExcludeCategoryId.archived.rawValue,
            icon: generateAvatarImage(size: CGSize(width: 40.0, height: 40.0), icon: generateTintedImage(image: UIImage(bundleImageName: "Chat List/Filters/Archive"), color: .white), cornerRadius: 12.0, color: .yellow),
            smallIcon: generateAvatarImage(size: CGSize(width: 40.0, height: 40.0), icon: generateTintedImage(image: UIImage(bundleImageName: "Chat List/Filters/Archive"), color: .white), iconScale: 0.6, cornerRadius: 6.0, circleCorners: true, color: .yellow),
            title: presentationData.strings.ChatListFolder_CategoryArchived
        ),
    ]
    var selectedCategories = Set<Int>()
    if filterData.excludeMuted {
        selectedCategories.insert(AdditionalExcludeCategoryId.muted.rawValue)
    }
    if filterData.excludeRead {
        selectedCategories.insert(AdditionalExcludeCategoryId.read.rawValue)
    }
    if filterData.excludeArchived {
        selectedCategories.insert(AdditionalExcludeCategoryId.archived.rawValue)
    }
    
    let controller = context.sharedContext.makeContactMultiselectionController(ContactMultiselectionControllerParams(context: context, mode: .chatSelection(ContactMultiselectionControllerMode.ChatSelection(
        title: presentationData.strings.ChatListFolder_ExcludeChatsTitle,
        searchPlaceholder: presentationData.strings.ChatListFilter_AddChatsSearchPlaceholder,
        selectedChats: Set(filterData.excludePeers),
        additionalCategories: ContactMultiselectionControllerAdditionalCategories(categories: additionalCategories, selectedCategories: selectedCategories),
        chatListFilters: allFilters
    )), filters: [], alwaysEnabled: true, limit: 100))
    controller.navigationPresentation = .modal
    let _ = (controller.result
    |> take(1)
    |> deliverOnMainQueue).start(next: { [weak controller] result in
        guard case let .result(peerIds, additionalCategoryIds) = result else {
            controller?.dismiss()
            return
        }
        
        var excludePeers: [EnginePeer.Id] = []
        for peerId in peerIds {
            switch peerId {
            case let .peer(id):
                excludePeers.append(id)
            default:
                break
            }
        }
        excludePeers.sort()
        
        if applyAutomatically {
            let _ = (context.engine.peers.updateChatListFiltersInteractively { filters in
                var filters = filters
                for i in 0 ..< filters.count {
                    if filters[i].id == filter.id {
                        if case let .filter(id, title, emoticon, data) = filter {
                            var updatedData = data
                            updatedData.excludeMuted = additionalCategoryIds.contains(AdditionalExcludeCategoryId.muted.rawValue)
                            updatedData.excludeRead = additionalCategoryIds.contains(AdditionalExcludeCategoryId.read.rawValue)
                            updatedData.excludeArchived = additionalCategoryIds.contains(AdditionalExcludeCategoryId.archived.rawValue)
                            updatedData.excludePeers = excludePeers
                            updatedData.includePeers.setPeers(updatedData.includePeers.peers.filter { !updatedData.excludePeers.contains($0) })
                            filters[i] = .filter(id: id, title: title, emoticon: emoticon, data: updatedData)
                        }
                    }
                }
                return filters
            }
            |> deliverOnMainQueue).start(next: { _ in
                controller?.dismiss()
            })
        } else {
            var filter = filter
            if case let .filter(id, title, emoticon, data) = filter {
                var updatedData = data
                updatedData.excludeMuted = additionalCategoryIds.contains(AdditionalExcludeCategoryId.muted.rawValue)
                updatedData.excludeRead = additionalCategoryIds.contains(AdditionalExcludeCategoryId.read.rawValue)
                updatedData.excludeArchived = additionalCategoryIds.contains(AdditionalExcludeCategoryId.archived.rawValue)
                updatedData.excludePeers = excludePeers
                updatedData.includePeers.setPeers(updatedData.includePeers.peers.filter { !updatedData.excludePeers.contains($0) })
                filter = .filter(id: id, title: title, emoticon: emoticon, data: updatedData)
            }
            updated(filter)
            controller?.dismiss()
        }
    })
    return controller
}

enum ChatListFilterType {
    case generic
    case unmuted
    case unread
    case channels
    case groups
    case bots
    case contacts
    case nonContacts
}

func chatListFilterType(_ data: ChatListFilterData) -> ChatListFilterType {
    let filterType: ChatListFilterType
    
    if data.categories == .all {
        if data.excludeRead {
            filterType = .unread
        } else if data.excludeMuted {
            filterType = .unmuted
        } else {
            filterType = .generic
        }
    } else {
        if data.categories == .channels {
            filterType = .channels
        } else if data.categories == .groups {
            filterType = .groups
        } else if data.categories == .bots {
            filterType = .bots
        } else if data.categories == .contacts {
            filterType = .contacts
        } else if data.categories == .nonContacts {
            filterType = .nonContacts
        } else {
            filterType = .generic
        }
    }
    
    return filterType
}

private extension ChatListFilter {
    var title: ChatFolderTitle {
        if case let .filter(_, title, _, _) = self {
            return title
        } else {
            return ChatFolderTitle(text: "", entities: [], enableAnimations: true)
        }
    }
    
    var emoticon: String? {
        if case let .filter(_, _, emoticon, _) = self {
            return emoticon
        } else {
            return nil
        }
    }
    
    var data: ChatListFilterData? {
        if case let .filter(_, _, _, data) = self {
            return data
        } else {
            return nil
        }
    }
}

private final class ChatListFilterPresetController: ItemListController {
    private let context: AccountContext
    
    private var currentLayout: ContainerViewLayout?
    
    var titleItemNode: (() -> ItemListFilterTitleInputItemNode?)?
    
    var currentInputMode: ListComposePollOptionComponent.InputMode?
    
    private var inputMediaNodeData: ChatEntityKeyboardInputNode.InputData?
    private var inputMediaNodeDataDisposable: Disposable?
    private var inputMediaNodeStateContext = ChatEntityKeyboardInputNode.StateContext()
    private var inputMediaInteraction: ChatEntityKeyboardInputNode.Interaction?
    private var inputMediaNode: ChatEntityKeyboardInputNode?
    private var inputMediaNodeBackground = SimpleLayer()
    
    private let inputMediaNodeDataPromise = Promise<ChatEntityKeyboardInputNode.InputData>()
    
    init<ItemGenerationArguments>(
        context: AccountContext,
        state: Signal<(ItemListControllerState, (ItemListNodeState, ItemGenerationArguments)),
        NoError>
    ) {
        self.context = context
        
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        super.init(presentationData: ItemListPresentationData(presentationData), updatedPresentationData: context.sharedContext.presentationData |> map(ItemListPresentationData.init(_:)), state: state, tabBarItem: nil)
        
        self.inputMediaNodeDataPromise.set(
            ChatEntityKeyboardInputNode.inputData(
                context: self.context,
                chatPeerId: nil,
                areCustomEmojiEnabled: true,
                hasTrending: false,
                hasSearch: true,
                hasStickers: false,
                hasGifs: false,
                hideBackground: true,
                sendGif: nil
            )
        )
        self.inputMediaNodeDataDisposable = (self.inputMediaNodeDataPromise.get()
        |> deliverOnMainQueue).start(next: { [weak self] value in
            guard let self else {
                return
            }
            self.inputMediaNodeData = value
        })
        
        self.inputMediaInteraction = ChatEntityKeyboardInputNode.Interaction(
            sendSticker: { _, _, _, _, _, _, _, _, _ in
                return false
            },
            sendEmoji: { _, _, _ in
            },
            sendGif: { _, _, _, _, _ in
                return false
            },
            sendBotContextResultAsGif: { _, _ , _, _, _, _ in
                return false
            },
            editGif: { _, _ in
            },
            updateChoosingSticker: { _ in
            },
            switchToTextInput: { [weak self] in
                guard let self else {
                    return
                }
                self.currentInputMode = .keyboard
                self.update(transition: .animated(duration: 0.4, curve: .spring))
            },
            dismissTextInput: {
            },
            insertText: { [weak self] text in
                guard let self else {
                    return
                }
                guard let titleItemNode = self.titleItemNode?() else {
                    return
                }
                guard let textFieldView = titleItemNode.textFieldView else {
                    return
                }
                
                if titleItemNode.textFieldState.isEditing {
                    textFieldView.insertText(text: text)
                }
            },
            backwardsDeleteText: { [weak self] in
                guard let self else {
                    return
                }
                guard let titleItemNode = self.titleItemNode?() else {
                    return
                }
                guard let textFieldView = titleItemNode.textFieldView else {
                    return
                }
                if titleItemNode.textFieldState.isEditing {
                    textFieldView.backwardsDeleteText()
                }
            },
            openStickerEditor: {
            },
            presentController: { [weak self] c, a in
                guard let self else {
                    return
                }
                self.present(c, in: .window(.root), with: a)
            },
            presentGlobalOverlayController: { [weak self] c, a in
                guard let self else {
                    return
                }
                self.presentInGlobalOverlay(c, with: a)
            },
            getNavigationController: { [weak self] () -> NavigationController? in
                guard let self else {
                    return nil
                }
                
                if let navigationController = self.navigationController as? NavigationController {
                    return navigationController
                }
                return nil
            },
            requestLayout: { [weak self] transition in
                guard let self else {
                    return
                }
                self.update(transition: transition)
            }
        )
    }
    
    @MainActor required init(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    deinit {
        self.inputMediaNodeDataDisposable?.dispose()
    }
    
    private func updateInputMediaNode(
        context: AccountContext,
        availableSize: CGSize,
        sideInsets: (left: CGFloat, right: CGFloat),
        bottomInset: CGFloat,
        inputHeight: CGFloat,
        effectiveInputHeight: CGFloat,
        metrics: LayoutMetrics,
        deviceMetrics: DeviceMetrics,
        transition: ComponentTransition
    ) -> CGFloat {
        let bottomInset: CGFloat = bottomInset + 8.0
        let bottomContainerInset: CGFloat = 0.0
        let needsInputActivation: Bool = !"".isEmpty
        
        var height: CGFloat = 0.0
        if case .emoji = self.currentInputMode, let inputData = self.inputMediaNodeData {
            let inputMediaNode: ChatEntityKeyboardInputNode
            var inputMediaNodeTransition = transition
            var animateIn = false
            if let current = self.inputMediaNode {
                inputMediaNode = current
            } else {
                animateIn = true
                inputMediaNodeTransition = inputMediaNodeTransition.withAnimation(.none)
                inputMediaNode = ChatEntityKeyboardInputNode(
                    context: context,
                    currentInputData: inputData,
                    updatedInputData: self.inputMediaNodeDataPromise.get(),
                    defaultToEmojiTab: true,
                    opaqueTopPanelBackground: false,
                    useOpaqueTheme: true,
                    interaction: self.inputMediaInteraction,
                    chatPeerId: nil,
                    stateContext: self.inputMediaNodeStateContext
                )
                inputMediaNode.clipsToBounds = true
                
                inputMediaNode.externalTopPanelContainerImpl = nil
                inputMediaNode.useExternalSearchContainer = true
                if inputMediaNode.view.superview == nil {
                    self.inputMediaNodeBackground.removeAllAnimations()
                    self.displayNode.layer.addSublayer(self.inputMediaNodeBackground)
                    self.displayNode.view.addSubview(inputMediaNode.view)
                }
                self.inputMediaNode = inputMediaNode
            }
            
            let presentationData = context.sharedContext.currentPresentationData.with { $0 }
            let presentationInterfaceState = ChatPresentationInterfaceState(
                chatWallpaper: .builtin(WallpaperSettings()),
                theme: presentationData.theme,
                preferredGlassType: .default,
                strings: presentationData.strings,
                dateTimeFormat: presentationData.dateTimeFormat,
                nameDisplayOrder: presentationData.nameDisplayOrder,
                limitsConfiguration: context.currentLimitsConfiguration.with { $0 },
                fontSize: presentationData.chatFontSize,
                bubbleCorners: presentationData.chatBubbleCorners,
                accountPeerId: context.account.peerId,
                mode: .standard(.default),
                chatLocation: .peer(id: context.account.peerId),
                subject: nil,
                greetingData: nil,
                pendingUnpinnedAllMessages: false,
                activeGroupCallInfo: nil,
                hasActiveGroupCall: false,
                threadData: nil,
                isGeneralThreadClosed: nil,
                replyMessage: nil,
                accountPeerColor: nil,
                businessIntro: nil
            )
            
            self.inputMediaNodeBackground.backgroundColor = presentationData.theme.rootController.navigationBar.opaqueBackgroundColor.cgColor
            
            let heightAndOverflow = inputMediaNode.updateLayout(width: availableSize.width, leftInset: sideInsets.left, rightInset: sideInsets.right, bottomInset: bottomInset, standardInputHeight: deviceMetrics.standardInputHeight(inLandscape: false), inputHeight: inputHeight < 100.0 ? inputHeight - bottomContainerInset : inputHeight, maximumHeight: availableSize.height, inputPanelHeight: 0.0, transition: .immediate, interfaceState: presentationInterfaceState, layoutMetrics: metrics, deviceMetrics: deviceMetrics, isVisible: true, isExpanded: false)
            let inputNodeHeight = heightAndOverflow.0
            let inputNodeFrame = CGRect(origin: CGPoint(x: 0.0, y: availableSize.height - inputNodeHeight), size: CGSize(width: availableSize.width, height: inputNodeHeight))
            
            let inputNodeBackgroundFrame = CGRect(origin: CGPoint(x: inputNodeFrame.minX, y: inputNodeFrame.minY - 6.0), size: CGSize(width: inputNodeFrame.width, height: inputNodeFrame.height + 6.0))
            
            if needsInputActivation {
                let inputNodeFrame = inputNodeFrame.offsetBy(dx: 0.0, dy: inputNodeHeight)
                ComponentTransition.immediate.setFrame(layer: inputMediaNode.layer, frame: inputNodeFrame)
                ComponentTransition.immediate.setFrame(layer: self.inputMediaNodeBackground, frame: inputNodeBackgroundFrame)
            }
            
            if animateIn {
                var targetFrame = inputNodeFrame
                targetFrame.origin.y = availableSize.height
                inputMediaNodeTransition.setFrame(layer: inputMediaNode.layer, frame: targetFrame)
                
                let inputNodeBackgroundTargetFrame = CGRect(origin: CGPoint(x: targetFrame.minX, y: targetFrame.minY - 6.0), size: CGSize(width: targetFrame.width, height: targetFrame.height + 6.0))
                
                inputMediaNodeTransition.setFrame(layer: self.inputMediaNodeBackground, frame: inputNodeBackgroundTargetFrame)
                
                transition.setFrame(layer: inputMediaNode.layer, frame: inputNodeFrame)
                transition.setFrame(layer: self.inputMediaNodeBackground, frame: inputNodeBackgroundFrame)
            } else {
                inputMediaNodeTransition.setFrame(layer: inputMediaNode.layer, frame: inputNodeFrame)
                inputMediaNodeTransition.setFrame(layer: self.inputMediaNodeBackground, frame: inputNodeBackgroundFrame)
            }
            
            height = heightAndOverflow.0
        } else {
            if let inputMediaNode = self.inputMediaNode {
                self.inputMediaNode = nil
                var targetFrame = inputMediaNode.frame
                targetFrame.origin.y = availableSize.height
                transition.setFrame(view: inputMediaNode.view, frame: targetFrame, completion: { [weak inputMediaNode] _ in
                    if let inputMediaNode {
                        Queue.mainQueue().after(0.3) { [inputMediaNode] in
                            inputMediaNode.layer.animateAlpha(from: 1.0, to: 0.0, duration: 0.35, removeOnCompletion: false, completion: { [weak inputMediaNode] _ in
                                inputMediaNode?.view.removeFromSuperview()
                            })
                        }
                    }
                })
                transition.setFrame(layer: self.inputMediaNodeBackground, frame: targetFrame, completion: { [weak self] _ in
                    Queue.mainQueue().after(0.3) {
                        guard let self else {
                            return
                        }
                        if self.currentInputMode == .keyboard {
                            self.inputMediaNodeBackground.animateAlpha(from: 1.0, to: 0.0, duration: 0.35, removeOnCompletion: false, completion: { [weak self] finished in
                                guard let self else {
                                    return
                                }
                                
                                if finished {
                                    self.inputMediaNodeBackground.removeFromSuperlayer()
                                }
                                self.inputMediaNodeBackground.removeAllAnimations()
                            })
                        }
                    }
                })
            }
        }
        
        return height
    }
    
    override func containerLayoutUpdated(_ layout: ContainerViewLayout, transition: ContainedViewLayoutTransition) {
        self.currentLayout = layout
        
        // The emoji keyboard keeps clear of a corner block at the bottom of a side strip (iPhone Duo, folded landscape-left);
        // elsewhere it spans the width as before.
        var inputSideInsets: (left: CGFloat, right: CGFloat) = (0.0, 0.0)
        if layout.safeInsets.left != layout.safeInsets.right {
            let standardInputHeight = layout.deviceMetrics.standardInputHeight(inLandscape: false)
            inputSideInsets = layout.sideInsets(forBandFrom: layout.size.height - standardInputHeight, to: layout.size.height)
        }
        let inputHeight = self.updateInputMediaNode(
            context: self.context,
            availableSize: layout.size,
            sideInsets: inputSideInsets,
            bottomInset: layout.intrinsicInsets.bottom,
            inputHeight: layout.inputHeight ?? 0.0,
            effectiveInputHeight: layout.deviceMetrics.standardInputHeight(inLandscape: false),
            metrics: layout.metrics,
            deviceMetrics: layout.deviceMetrics,
            transition: ComponentTransition(transition)
        )
        
        var innerLayout = layout
        innerLayout.inputHeight = max(innerLayout.inputHeight ?? 0.0, inputHeight)
        
        super.containerLayoutUpdated(innerLayout, transition: transition)
    }
    
    func update(transition: ContainedViewLayoutTransition) {
        if let currentLayout = self.currentLayout {
            self.containerLayoutUpdated(currentLayout, transition: transition)
        }
    }
}

public func chatListFilterPresetController(context: AccountContext, currentPreset initialPreset: ChatListFilter?, updated: @escaping ([ChatListFilter]) -> Void) -> ViewController {
    let initialName: ChatFolderTitle
    if let initialPreset {
        initialName = initialPreset.title
    } else {
        initialName = ChatFolderTitle(text: "", entities: [], enableAnimations: true)
    }
    var initialState = ChatListFilterPresetControllerState(
        isExisting: initialPreset?.id != nil,
        name: initialName,
        changedName: initialPreset != nil,
        color: initialPreset?.data?.color,
        includeCategories: initialPreset?.data?.categories ?? [],
        excludeMuted: initialPreset?.data?.excludeMuted ?? false,
        excludeRead: initialPreset?.data?.excludeRead ?? false,
        excludeArchived: initialPreset?.data?.excludeArchived ?? false,
        additionallyIncludePeers: initialPreset?.data?.includePeers.peers ?? [],
        additionallyExcludePeers: initialPreset?.data?.excludePeers ?? [],
        expandedSections: []
    )
    initialState.colorUpdated = true
    
    let updatedCurrentPreset: Signal<ChatListFilter?, NoError>
    if let initialPreset {
        updatedCurrentPreset = context.engine.peers.updatedChatListFilters()
        |> map { filters -> ChatListFilter? in
            return filters.first(where: { $0.id == initialPreset.id })
        }
        |> distinctUntilChanged
    } else {
        updatedCurrentPreset = .single(nil)
    }
    
    var withController: (((ChatListFilterPresetController) -> Void) -> Void)?
    
    let stateValue = Atomic(value: initialState)
    let statePromise = ValuePromise(initialState, ignoreRepeated: true)
    let updateState: ((ChatListFilterPresetControllerState) -> ChatListFilterPresetControllerState) -> Void = { f in
        statePromise.set(stateValue.modify { current in
            var state = f(current)
            if !state.changedName {
                let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                var includePeers = ChatListFilterIncludePeers()
                includePeers.setPeers(state.additionallyIncludePeers)
                let filter: ChatListFilter = .filter(id: initialPreset?.id ?? -1, title: state.name, emoticon: initialPreset?.emoticon, data: ChatListFilterData(isShared: initialPreset?.data?.isShared ?? false, hasSharedLinks: initialPreset?.data?.hasSharedLinks ?? false, categories: state.includeCategories, excludeMuted: state.excludeMuted, excludeRead: state.excludeRead, excludeArchived: state.excludeArchived, includePeers: includePeers, excludePeers: state.additionallyExcludePeers, color: state.color))
                if let data = filter.data {
                    switch chatListFilterType(data) {
                    case .generic:
                        state.name = initialName
                    case .unmuted:
                        state.name = ChatFolderTitle(text: presentationData.strings.ChatListFolder_NameNonMuted, entities: [], enableAnimations: true)
                    case .unread:
                        state.name = ChatFolderTitle(text: presentationData.strings.ChatListFolder_NameUnread, entities: [], enableAnimations: true)
                    case .channels:
                        state.name = ChatFolderTitle(text: presentationData.strings.ChatListFolder_NameChannels, entities: [], enableAnimations: true)
                    case .groups:
                        state.name = ChatFolderTitle(text: presentationData.strings.ChatListFolder_NameGroups, entities: [], enableAnimations: true)
                    case .bots:
                        state.name = ChatFolderTitle(text: presentationData.strings.ChatListFolder_NameBots, entities: [], enableAnimations: true)
                    case .contacts:
                        state.name = ChatFolderTitle(text: presentationData.strings.ChatListFolder_NameContacts, entities: [], enableAnimations: true)
                    case .nonContacts:
                        state.name = ChatFolderTitle(text: presentationData.strings.ChatListFolder_NameNonContacts, entities: [], enableAnimations: true)
                    }
                }
            }
            return state
        })
        withController?({ c in
            let state = stateValue.with({ $0 })
            c.currentInputMode = state.nameInputMode
            c.update(transition: .animated(duration: 0.5, curve: .spring))
        })
    }
    var skipStateAnimation = false
    
    let actionsDisposable = DisposableSet()
    
    let addPeerDisposable = MetaDisposable()
    actionsDisposable.add(addPeerDisposable)
    
    var presentControllerImpl: ((ViewController, Any?) -> Void)?
    var pushControllerImpl: ((ViewController) -> Void)?
    var dismissImpl: (() -> Void)?
    var focusOnNameImpl: (() -> Void)?
    var clearFocusImpl: (() -> Void)?
    var applyImpl: ((Bool, @escaping () -> Void) -> Void)?
    var getControllerImpl: (() -> ViewController?)?
    var presentInGlobalOverlayImpl: ((ViewController) -> Void)?
    var pushPremiumController: ((ViewController) -> Void)?
    
    let sharedLinks = Promise<[ExportedChatFolderLink]?>(nil)
    if let initialPreset {
        sharedLinks.set(Signal<[ExportedChatFolderLink]?, NoError>.single(nil) |> then(context.engine.peers.getExportedChatFolderLinks(id: initialPreset.id)))
    }
    
    let currentPeers = Atomic<[EnginePeer.Id: EngineRenderedPeer]>(value: [:])
    let stateWithPeers = statePromise.get()
    |> mapToSignal { state -> Signal<(ChatListFilterPresetControllerState, [EngineRenderedPeer], [EngineRenderedPeer]), NoError> in
        let currentPeersValue = currentPeers.with { $0 }
        var included: [EngineRenderedPeer] = []
        var excluded: [EngineRenderedPeer] = []
        var missingPeers = false
        for peerId in state.additionallyIncludePeers {
            if let peer = currentPeersValue[peerId] {
                included.append(peer)
            } else {
                missingPeers = true
            }
        }
        for peerId in state.additionallyExcludePeers {
            if let peer = currentPeersValue[peerId] {
                excluded.append(peer)
            } else {
                missingPeers = true
            }
        }
        if missingPeers {
            return context.engine.data.get(
                EngineDataMap(
                    state.additionallyIncludePeers.map { peerId -> TelegramEngine.EngineData.Item.Peer.RenderedPeer in
                        return TelegramEngine.EngineData.Item.Peer.RenderedPeer(id: peerId)
                    }
                ),
                EngineDataMap(
                    state.additionallyExcludePeers.map { peerId -> TelegramEngine.EngineData.Item.Peer.RenderedPeer in
                        return TelegramEngine.EngineData.Item.Peer.RenderedPeer(id: peerId)
                    }
                )
            )
            |> map { additionallyIncludePeers, additionallyExcludePeers -> (ChatListFilterPresetControllerState, [EngineRenderedPeer], [EngineRenderedPeer]) in
                var included: [EngineRenderedPeer] = []
                var excluded: [EngineRenderedPeer] = []
                var allPeers: [EnginePeer.Id: EngineRenderedPeer] = [:]
                for peerId in state.additionallyIncludePeers {
                    if let renderedPeerValue = additionallyIncludePeers[peerId], let renderedPeer = renderedPeerValue {
                        included.append(renderedPeer)
                        allPeers[renderedPeer.peerId] = renderedPeer
                    }
                }
                for peerId in state.additionallyExcludePeers {
                    if let renderedPeerValue = additionallyExcludePeers[peerId], let renderedPeer = renderedPeerValue {
                        excluded.append(renderedPeer)
                        allPeers[renderedPeer.peerId] = renderedPeer
                    }
                }
                let _ = currentPeers.swap(allPeers)
                return (state, included, excluded)
            }
        } else {
            return .single((state, included, excluded))
        }
    }
    
    let arguments = ChatListFilterPresetControllerArguments(
        context: context,
        updateState: { f in
            updateState(f)
        },
        updateName: { name in
            if name != stateValue.with({ $0 }).name {
                updateState { current in
                    var name = name
                    name.enableAnimations = current.name.enableAnimations
                    
                    var state = current
                    state.name = name
                    state.changedName = true
                    return state
                }
            }
        },
        toggleNameInputMode: {
            updateState { current in
                var state = current
                if state.nameInputMode == .emoji {
                    state.nameInputMode = .keyboard
                } else {
                    state.nameInputMode = .emoji
                }
                return state
            }
            focusOnNameImpl?()
        },
        toggleNameAnimations: {
            updateState { current in
                var name = current.name
                name.enableAnimations = !current.name.enableAnimations
                
                var state = current
                state.name = name
                state.changedName = true
                return state
            }
        },
        openAddIncludePeer: {
            let _ = combineLatest(
                queue: Queue.mainQueue(),
                context.engine.data.get(
                    TelegramEngine.EngineData.Item.Peer.Peer(id: context.account.peerId),
                    TelegramEngine.EngineData.Item.Configuration.UserLimits(isPremium: false),
                    TelegramEngine.EngineData.Item.Configuration.UserLimits(isPremium: true)
                ),
                stateWithPeers |> take(1),
                updatedCurrentPreset |> take(1)
            ).start(next: { result, state, currentPreset in
                let (accountPeer, limits, premiumLimits) = result
                let isPremium = accountPeer?.isPremium ?? false
                
                let (_, currentIncludePeers, _) = state

                let limit = limits.maxFolderChatsCount
                let premiumLimit = premiumLimits.maxFolderChatsCount
                
                if currentIncludePeers.count >= premiumLimit {
                    let controller = PremiumLimitScreen(context: context, subject: .chatsPerFolder, count: Int32(currentIncludePeers.count), action: {
                        return true
                    })
                    pushControllerImpl?(controller)
                    return
                } else if currentIncludePeers.count >= limit && !isPremium {
                    var replaceImpl: ((ViewController) -> Void)?
                    let controller = PremiumLimitScreen(context: context, subject: .chatsPerFolder, count: Int32(currentIncludePeers.count), action: {
                        let controller = PremiumIntroScreen(context: context, source: .chatsPerFolder)
                        replaceImpl?(controller)
                        return true
                    })
                    replaceImpl = { [weak controller] c in
                        controller?.replace(with: c)
                    }
                    pushControllerImpl?(controller)
                    return
                }
                
                let state = stateValue.with { $0 }
                var includePeers = ChatListFilterIncludePeers()
                includePeers.setPeers(state.additionallyIncludePeers)
                let filter: ChatListFilter = .filter(id: currentPreset?.id ?? -1, title: state.name, emoticon: currentPreset?.emoticon, data: ChatListFilterData(isShared: currentPreset?.data?.isShared ?? false, hasSharedLinks: currentPreset?.data?.hasSharedLinks ?? false, categories: state.includeCategories, excludeMuted: state.excludeMuted, excludeRead: state.excludeRead, excludeArchived: state.excludeArchived, includePeers: includePeers, excludePeers: state.additionallyExcludePeers, color: state.color))
                
                let _ = (context.engine.peers.currentChatListFilters()
                |> deliverOnMainQueue).start(next: { filters in
                    let controller = internalChatListFilterAddChatsController(context: context, filter: filter, allFilters: filters, applyAutomatically: false, limit: limits.maxFolderChatsCount, premiumLimit: premiumLimits.maxFolderChatsCount, isPremium: isPremium, updated: { filter in
                        skipStateAnimation = true
                        updateState { state in
                            var state = state
                            state.additionallyIncludePeers = filter.data?.includePeers.peers ?? []
                            state.additionallyExcludePeers = filter.data?.excludePeers ?? []
                            state.includeCategories = filter.data?.categories ?? []
                            return state
                        }
                    }, presentUndo: { content in
                        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                        presentControllerImpl?(UndoOverlayController(presentationData: presentationData, content: content, elevatedLayout: false, animateInAsReplacement: false, action: { _ in return false }), nil)
                    })
                    presentControllerImpl?(controller, ViewControllerPresentationArguments(presentationAnimation: .modalSheet))
                })
            })
        },
        openAddExcludePeer: {
            let _ = (updatedCurrentPreset
            |> take(1)
            |> deliverOnMainQueue).start(next: { currentPreset in
                let state = stateValue.with { $0 }
                var includePeers = ChatListFilterIncludePeers()
                includePeers.setPeers(state.additionallyIncludePeers)
                let filter: ChatListFilter = .filter(id: currentPreset?.id ?? -1, title: state.name, emoticon: currentPreset?.emoticon, data: ChatListFilterData(isShared: currentPreset?.data?.isShared ?? false, hasSharedLinks: currentPreset?.data?.hasSharedLinks ?? false, categories: state.includeCategories, excludeMuted: state.excludeMuted, excludeRead: state.excludeRead, excludeArchived: state.excludeArchived, includePeers: includePeers, excludePeers: state.additionallyExcludePeers, color: state.color))
                
                let _ = (context.engine.peers.currentChatListFilters()
                |> deliverOnMainQueue).start(next: { filters in
                    let controller = internalChatListFilterExcludeChatsController(context: context, filter: filter, allFilters: filters, applyAutomatically: false, updated: { filter in
                        skipStateAnimation = true
                        updateState { state in
                            var updatedState = state
                            updatedState.additionallyIncludePeers = filter.data?.includePeers.peers ?? []
                            updatedState.additionallyExcludePeers = filter.data?.excludePeers ?? []
                            updatedState.includeCategories = filter.data?.categories ?? []
                            updatedState.excludeRead = filter.data?.excludeRead ?? false
                            updatedState.excludeMuted = filter.data?.excludeMuted ?? false
                            updatedState.excludeArchived = filter.data?.excludeArchived ?? false
                            return updatedState
                        }
                    })
                    presentControllerImpl?(controller, ViewControllerPresentationArguments(presentationAnimation: .modalSheet))
                })
            })
        },
        deleteIncludePeer: { peerId in
            updateState { state in
                var state = state
                if let index = state.additionallyIncludePeers.firstIndex(of: peerId) {
                    state.additionallyIncludePeers.remove(at: index)
                }
                return state
            }
            
            let _ = (updatedCurrentPreset |> take(1) |> deliverOnMainQueue).start(next: { currentPreset in
                if let currentPreset, let data = currentPreset.data, data.hasSharedLinks {
                    let title: String
                    let text: String
                    
                    let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                    
                    title = presentationData.strings.ChatListFilter_ToastChatsRemovedTitle(1)
                    text = presentationData.strings.ChatListFilter_ToastChatsRemovedText
                    
                    presentControllerImpl?(UndoOverlayController(presentationData: presentationData, content: .universal(animation: "anim_remove_from_folder", scale: 0.1, colors: ["__allcolors__": UIColor.white], title: title, text: text, customUndoText: nil, timeout: nil), elevatedLayout: false, animateInAsReplacement: false, action: { _ in return false }), nil)
                }
            })
        },
        deleteExcludePeer: { peerId in
            updateState { state in
                var state = state
                if let index = state.additionallyExcludePeers.firstIndex(of: peerId) {
                    state.additionallyExcludePeers.remove(at: index)
                }
                return state
            }
        },
        setItemIdWithRevealedOptions: { itemId, fromItemId in
            updateState { state in
                var state = state
                if (itemId == nil && fromItemId == state.revealedItemId) || (itemId != nil && fromItemId == nil) {
                    state.revealedItemId = itemId
                }
                return state
            }
        },
        deleteIncludeCategory: { category in
            updateState { state in
                var state = state
                state.includeCategories.remove(category.category)
                return state
            }
        },
        deleteExcludeCategory: { category in
            updateState { state in
                var state = state
                switch category {
                case .muted:
                    state.excludeMuted = false
                case .read:
                    state.excludeRead = false
                case .archived:
                    state.excludeArchived = false
                }
                return state
            }
        },
        clearFocus: {
            clearFocusImpl?()
        },
        focusOnName: {
            focusOnNameImpl?()
        },
        expandSection: { section in
            updateState { state in
                var state = state
                state.expandedSections.insert(section)
                return state
            }
        },
        createLink: {
            if initialPreset == nil {
                let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                let text = presentationData.strings.ChatListFilter_AlertCreateFolderBeforeSharingText
                presentControllerImpl?(textAlertController(context: context, title: nil, text: text, actions: [TextAlertAction(type: .defaultAction, title: presentationData.strings.Common_OK, action: {})]), nil)
            } else {
                let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                
                let state = stateValue.with({ $0 })
                if state.additionallyIncludePeers.isEmpty {
                    let text = presentationData.strings.ChatListFilter_ErrorShareInvalidFolder
                    presentControllerImpl?(textAlertController(context: context, title: nil, text: text, actions: [TextAlertAction(type: .defaultAction, title: presentationData.strings.Common_OK, action: {})]), nil)
                    
                    return
                }
                
                let statusController = OverlayStatusController(theme: presentationData.theme, type: .loading(cancelled: nil))
                presentControllerImpl?(statusController, nil)
                
                applyImpl?(true, { [weak statusController] in
                    let state = stateValue.with({ $0 })
                    
                    let _ = (updatedCurrentPreset |> take(1) |> deliverOnMainQueue).start(next: { currentPreset in
                        if let currentPreset, let data = currentPreset.data {
                            var unavailableText: String?
                            if !data.categories.isEmpty {
                                unavailableText = presentationData.strings.ChatListFilter_ErrorShareInvalidFolder
                            } else if data.excludeArchived || data.excludeRead || data.excludeMuted {
                                unavailableText = presentationData.strings.ChatListFilter_ErrorShareInvalidFolder
                            } else if !data.excludePeers.isEmpty {
                                unavailableText = presentationData.strings.ChatListFilter_ErrorShareInvalidFolder
                            }
                            if let unavailableText {
                                statusController?.dismiss()
                                
                                let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                                presentControllerImpl?(textAlertController(context: context, title: nil, text: unavailableText, actions: [TextAlertAction(type: .defaultAction, title: presentationData.strings.Common_OK, action: {})]), nil)
                                
                                return
                            }
                            
                            var statusController = statusController
                            
                            var previousLink: ExportedChatFolderLink?
                            openCreateChatListFolderLink(context: context, folderId: currentPreset.id, checkIfExists: false, title: currentPreset.title, peerIds: state.additionallyIncludePeers, pushController: { c in
                                pushControllerImpl?(c)
                            }, presentController: { c in
                                presentControllerImpl?(c, nil)
                            }, pushPremiumController: { c in
                                pushPremiumController?(c)
                            }, completed: {
                                statusController?.dismiss()
                                statusController = nil
                            }, linkUpdated: { updatedLink in
                                let previousLinkValue = previousLink
                                previousLink = updatedLink
                                
                                let _ = (sharedLinks.get() |> take(1) |> deliverOnMainQueue).start(next: { links in
                                    var links = links ?? []
                                    
                                    if let updatedLink {
                                        if let index = links.firstIndex(where: { $0.link == updatedLink.link }) {
                                            links[index] = updatedLink
                                        } else {
                                            links.insert(updatedLink, at: 0)
                                        }
                                    } else if let previousLinkValue {
                                        if let index = links.firstIndex(where: { $0.link == previousLinkValue.link }) {
                                            links.remove(at: index)
                                        }
                                    }
                                    sharedLinks.set(.single(links))
                                })
                            })
                        } else {
                            statusController?.dismiss()
                        }
                    })
                })
            }
        }, openLink: { link in
            let _ = (updatedCurrentPreset |> take(1) |> deliverOnMainQueue).start(next: { currentPreset in
                if let currentPreset, let _ = currentPreset.data {
                    applyImpl?(false, {
                        let state = stateValue.with({ $0 })
                        pushControllerImpl?(folderInviteLinkListController(context: context, filterId: currentPreset.id, title: currentPreset.title, allPeerIds: state.additionallyIncludePeers, currentInvitation: link, linkUpdated: { updatedLink in
                            if updatedLink != link {
                                let _ = (sharedLinks.get() |> take(1) |> deliverOnMainQueue).start(next: { links in
                                    var links = links ?? []
                                    
                                    if let updatedLink {
                                        if let index = links.firstIndex(where: { $0.link == link.link }) {
                                            links[index] = updatedLink
                                        } else {
                                            links.insert(updatedLink, at: 0)
                                        }
                                        sharedLinks.set(.single(links))
                                    } else {
                                        if let index = links.firstIndex(where: { $0.link == link.link }) {
                                            links.remove(at: index)
                                            sharedLinks.set(.single(links))
                                        }
                                    }
                                })
                            }
                        }, presentController: { c in
                            presentControllerImpl?(c, nil)
                        }))
                    })
                }
            })
        },
        removeLink: { link in
            let _ = (updatedCurrentPreset |> take(1) |> deliverOnMainQueue).start(next: { currentPreset in
                if let currentPreset {
                    let _ = (sharedLinks.get() |> take(1) |> deliverOnMainQueue).start(next: { links in
                        var links = links ?? []
                        
                        if let index = links.firstIndex(where: { $0.link == link.link }) {
                            links.remove(at: index)
                        }
                        sharedLinks.set(.single(links))
                        
                        actionsDisposable.add(context.engine.peers.deleteChatFolderLink(filterId: currentPreset.id, link: link).start())
                    })
                }
            })
        },
        linkContextAction: { invite, node, gesture in
            let _ = (updatedCurrentPreset |> take(1) |> deliverOnMainQueue).start(next: { currentPreset in
                guard let node = node as? ContextExtractedContentContainingNode, let controller = getControllerImpl?(), let invite = invite, let currentPreset else {
                    return
                }
                
                let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                var items: [ContextMenuItem] = []
                
                items.append(.action(ContextMenuActionItem(text: presentationData.strings.InviteLink_ContextCopy, icon: { theme in
                    return generateTintedImage(image: UIImage(bundleImageName: "Chat/Context Menu/Copy"), color: theme.contextMenu.primaryColor)
                }, action: { _, f in
                    f(.default)
                    
                    //dismissTooltipsImpl?()
                    
                    UIPasteboard.general.string = invite.link
                    
                    let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                    presentControllerImpl?(UndoOverlayController(presentationData: presentationData, content: .linkCopied(title: nil, text: presentationData.strings.InviteLink_InviteLinkCopiedText), elevatedLayout: false, animateInAsReplacement: false, action: { _ in return false }), nil)
                })))
                
                items.append(.action(ContextMenuActionItem(text: presentationData.strings.InviteLink_ContextGetQRCode, icon: { theme in
                    return generateTintedImage(image: UIImage(bundleImageName: "Settings/QrIcon"), color: theme.contextMenu.primaryColor)
                }, action: { _, f in
                    f(.dismissWithoutContent)
                    
                    presentControllerImpl?(QrCodeScreen(context: context, updatedPresentationData: nil, subject: .chatFolder(slug: invite.slug)), nil)
                })))
                
                items.append(.action(ContextMenuActionItem(text: presentationData.strings.InviteLink_ContextRevoke, textColor: .destructive, icon: { theme in
                    return generateTintedImage(image: UIImage(bundleImageName: "Chat/Context Menu/Delete"), color: theme.contextMenu.destructiveColor)
                }, action: { _, f in
                    f(.dismissWithoutContent)
                    
                    let _ = (sharedLinks.get() |> take(1) |> deliverOnMainQueue).start(next: { links in
                        var links = links ?? []
                        if let index = links.firstIndex(where: { $0.link == invite.link }) {
                            links.remove(at: index)
                        }
                        sharedLinks.set(.single(links))
                    })
                    
                    let _ = (context.engine.peers.editChatFolderLink(filterId: currentPreset.id, link: invite, title: nil, peerIds: nil, revoke: true)
                             |> deliverOnMainQueue).start(completed: {
                        let _ = (context.engine.peers.deleteChatFolderLink(filterId: currentPreset.id, link: invite)
                                 |> deliverOnMainQueue).start(completed: {
                        })
                    })
                })))
                
                let contextController = makeContextController(presentationData: presentationData, source: .extracted(InviteLinkContextExtractedContentSource(controller: controller, sourceNode: node, keepInPlace: false, blurBackground: true)), items: .single(ContextController.Items(content: .list(items))), gesture: gesture)
                presentInGlobalOverlayImpl?(contextController)
            })
        },
        peerContextAction: { peer, node, gesture, location in
            let chatController = context.sharedContext.makeChatController(context: context, chatLocation: .peer(id: peer.id), subject: nil, botStart: nil, mode: .standard(.previewing), params: nil)
            chatController.canReadHistory.set(false)
            let presentationData = context.sharedContext.currentPresentationData.with { $0 }
            
            var items: [ContextMenuItem] = []
            items.append(.action(ContextMenuActionItem(text: presentationData.strings.ChatList_Context_RemoveFromFolder, textColor: .destructive, icon: { theme in
                return generateTintedImage(image: UIImage(bundleImageName: "Chat/Context Menu/Delete"), color: theme.contextMenu.destructiveColor)
            }, action: { _, f in
                f(.dismissWithoutContent)
                
                updateState { state in
                    var state = state
                    if let index = state.additionallyExcludePeers.firstIndex(of: peer.id) {
                        state.additionallyExcludePeers.remove(at: index)
                    }
                    if let index = state.additionallyIncludePeers.firstIndex(of: peer.id) {
                        state.additionallyIncludePeers.remove(at: index)
                    }
                    return state
                }
            
                let _ = (updatedCurrentPreset |> take(1) |> deliverOnMainQueue).start(next: { currentPreset in
                    if let currentPreset, let data = currentPreset.data, data.hasSharedLinks {
                        let title: String
                        let text: String
                        
                        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                        
                        title = presentationData.strings.ChatListFilter_ToastChatsRemovedTitle(1)
                        text = presentationData.strings.ChatListFilter_ToastChatsRemovedText
                        
                        presentControllerImpl?(UndoOverlayController(presentationData: presentationData, content: .universal(animation: "anim_remove_from_folder", scale: 0.1, colors: ["__allcolors__": UIColor.white], title: title, text: text, customUndoText: nil, timeout: nil), elevatedLayout: false, animateInAsReplacement: false, action: { _ in return false }), nil)
                    }
                })
            })))
            
            let contextController = makeContextController(presentationData: presentationData, source: .controller(ContextControllerContentSourceImpl(controller: chatController, sourceNode: node)), items: .single(ContextController.Items(content: .list(items))), gesture: gesture)
            presentInGlobalOverlayImpl?(contextController)
        },
        updateTagColor: { color in
            updateState { state in
                var state = state
                state.color = color
                state.colorUpdated = true
                return state
            }
        },
        openTagColorPremium: {
            var replaceImpl: ((ViewController) -> Void)?
            let controller = context.sharedContext.makePremiumDemoController(context: context, subject: .folderTags, forceDark: false, action: {
                let controller = context.sharedContext.makePremiumIntroController(context: context, source: .folderTags, forceDark: false, dismissed: nil)
                replaceImpl?(controller)
            }, dismissed: nil)
            replaceImpl = { [weak controller] c in
                controller?.replace(with: c)
            }
            pushControllerImpl?(controller)
        }
    )
        
    arguments.classifySelection = { [weak arguments] in
        guard let arguments = arguments, let config = chaigramSummaryProvider(), let host = config.translationURL?.host else { return }
        let ids = stateValue.with { $0.additionallyIncludePeers }
        guard (1...4).contains(ids.count), Set(ids).count == ids.count else { return }
        let notice: (String) -> Void = { text in
            presentControllerImpl?(textAlertController(context: context, title: nil, text: text, actions: [TextAlertAction(type: .defaultAction, title: "好", action: {})]), nil)
        }
        arguments.clearFocus()
        let preview = context.engine.data.get(
            EngineDataMap(ids.map { TelegramEngine.EngineData.Item.Peer.Peer(id: $0) }),
            EngineDataMap(ids.map { TelegramEngine.EngineData.Item.Peer.AboutText(id: $0) })
        )
        |> deliverOnMainQueue
        arguments.chaigramTask.set(preview.start(next: { [weak arguments] peers, details in
            guard arguments != nil, stateValue.with({ $0.additionallyIncludePeers }) == ids else { return }
            var batch: [ChaigramPreview] = []
            for id in ids {
                guard let item = peers[id], let peer = item, let candidate = ChaigramCandidate(peer), candidate.isPublic,
                      case let .channel(channel) = peer, !channel.flags.contains(.copyProtectionEnabled) else {
                    notice("只整理已加入、允许分享的公开群组和频道。未发送任何内容。")
                    return
                }
                let about: String
                if case let .known(value)? = details[id] { about = value ?? "" } else { about = "" }
                let title = ChaigramPreview.clean(candidate.title, limit: 24)
                guard !title.isEmpty else { notice("没有可用的公开名称。"); return }
                batch.append(ChaigramPreview(title: title, about: ChaigramPreview.clean(about, limit: 56)))
            }
            guard let data = try? JSONEncoder().encode(batch), let payload = String(data: data, encoding: .utf8) else { return }
            let text = "只向 " + host + " 发送以下名称和简介，不发送消息。\n\n" + batch.map { $0.title + " · " + $0.about }.joined(separator: "\n")
            let run = TextAlertAction(type: .defaultAction, title: "发送并归类", action: { [weak arguments] in
                guard let arguments = arguments, let live = chaigramSummaryProvider(), live.translationURL == config.translationURL,
                      live.model == config.model, stateValue.with({ $0.additionallyIncludePeers }) == ids else { return }
                let request = chaigramClassifyFolders(payload, labels: ChaigramPreview.labels, configuration: live)
                arguments.chaigramTask.set((request |> deliverOnMainQueue).start(next: { [weak arguments] response in
                    guard arguments != nil, stateValue.with({ $0.additionallyIncludePeers }) == ids else { return }
                    guard let groups = ChaigramPreview.suggestions(response, ids: ids) else { notice("结果格式有误，已保留原选择。"); return }
                    var actions = [TextAlertAction(type: .genericAction, title: "取消", action: {})]
                    for group in groups {
                        actions.append(TextAlertAction(type: .defaultAction, title: group.title + " · " + String(group.ids.count), action: { [weak arguments] in
                            arguments?.updateState { state in
                                guard !state.isExisting, state.additionallyIncludePeers == ids, state.includeCategories.isEmpty,
                                      state.additionallyExcludePeers.isEmpty else { return state }
                                var copy = state
                                if copy.name.text.isEmpty { copy.name = ChatFolderTitle(text: group.title, entities: [], enableAnimations: true) }
                                copy.changedName = true
                                copy.additionallyIncludePeers = group.ids
                                return copy
                            }
                        }))
                    }
                    presentControllerImpl?(textAlertController(context: context, title: "选择要保留的一组", text: "仅更新草稿，检查后再创建。", actions: actions), nil)
                }, error: { _ in notice("整理服务暂不可用，已保留原选择。") }))
            })
            presentControllerImpl?(textAlertController(context: context, title: "AI 归类", text: text, actions: [TextAlertAction(type: .genericAction, title: "取消", action: {}), run]), nil)
        }))
    }
    var attemptNavigationImpl: ((@escaping (Bool) -> Void) -> Void)?
    applyImpl = { waitForSync, completed in
        let _ = (updatedCurrentPreset |> take(1) |> deliverOnMainQueue).start(next: { currentPreset in
            let state = stateValue.with { $0 }
            
            var includePeers = ChatListFilterIncludePeers()
            includePeers.setPeers(state.additionallyIncludePeers)
            
            let _ = (context.engine.peers.updateChatListFiltersInteractively { filters in
                var filterId = currentPreset?.id ?? -1
                if currentPreset == nil {
                    filterId = context.engine.peers.generateNewChatListFilterId(filters: filters)
                }
                var updatedFilter: ChatListFilter = .filter(id: filterId, title: state.name, emoticon: currentPreset?.emoticon, data: ChatListFilterData(isShared: currentPreset?.data?.isShared ?? false, hasSharedLinks: currentPreset?.data?.hasSharedLinks ?? false, categories: state.includeCategories, excludeMuted: state.excludeMuted, excludeRead: state.excludeRead, excludeArchived: state.excludeArchived, includePeers: includePeers, excludePeers: state.additionallyExcludePeers, color: state.color))
                
                var filters = filters
                if let _ = currentPreset {
                    var found = false
                    for i in 0 ..< filters.count {
                        if filters[i].id == updatedFilter.id, case let .filter(_, _, _, data) = filters[i] {
                            var updatedData = updatedFilter.data ?? data
                            var includePeers = data.includePeers
                            includePeers.setPeers(state.additionallyIncludePeers)
                            updatedData.includePeers = includePeers
                            updatedFilter = .filter(id: filterId, title: state.name, emoticon: currentPreset?.emoticon, data: updatedData)
                            filters[i] = updatedFilter
                            found = true
                        }
                    }
                    if !found {
                        filters = filters.filter { listFilter in
                            if listFilter.title == updatedFilter.title && listFilter.data == updatedFilter.data {
                                return false
                            }
                            return true
                        }
                        filters.append(updatedFilter)
                    }
                    //currentPreset = updatedFilter
                } else {
                    filters.append(updatedFilter)
                }
                return filters
            }
            |> deliverOnMainQueue).start(next: { filters in
                updated(filters)
                
                if waitForSync {
                    let _ = (context.engine.peers.chatListFiltersAreSynced()
                    |> filter { $0 }
                    |> take(1)
                    |> deliverOnMainQueue).start(next: { _ in
                        completed()
                    })
                } else {
                    completed()
                }
            })
        })
    }
    
    var previousState = stateValue.with { $0 }
    var previousSharedLinks: [ExportedChatFolderLink]?
    var hadLinks: Bool = false
    
    let signal = combineLatest(queue: .mainQueue(),
        context.sharedContext.presentationData,
        stateWithPeers,
        context.account.postbox.peerView(id: context.account.peerId),
        context.engine.data.get(
            TelegramEngine.EngineData.Item.Configuration.UserLimits(isPremium: true)
        ),
        sharedLinks.get(),
        updatedCurrentPreset
    )
    |> deliverOnMainQueue
    |> map { presentationData, stateWithPeers, peerView, premiumLimits, sharedLinks, currentPreset -> (ItemListControllerState, (ItemListNodeState, Any)) in
        var presentationData = presentationData

        let updatedTheme = presentationData.theme.withModalBlocksBackground()
        presentationData = presentationData.withUpdated(theme: updatedTheme)
        
        let (state, includePeers, excludePeers) = stateWithPeers
        
        let isPremium = peerView.peers[peerView.peerId]?.isPremium ?? false
        
        let leftNavigationButton = ItemListNavigationButton(content: .icon(.close), style: .regular, enabled: true, action: {
            if let attemptNavigationImpl {
                attemptNavigationImpl({ value in
                    if value {
                        dismissImpl?()
                    }
                })
            } else {
                dismissImpl?()
            }
        })
        let rightNavigationButton = ItemListNavigationButton(content: .icon(.done), style: .bold, enabled: state.isComplete, action: {
            applyImpl?(false, {
                dismissImpl?()
            })
        })
        
        let previousStateValue = previousState
        previousState = state
        if previousStateValue.expandedSections != state.expandedSections {
            skipStateAnimation = true
        }
        var crossfadeAnimation = false
        if previousSharedLinks == nil && sharedLinks != nil {
            skipStateAnimation = true
            crossfadeAnimation = true
        }
        previousSharedLinks = sharedLinks
        
        if let sharedLinks, !sharedLinks.isEmpty {
            hadLinks = true
        }
        
        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(currentPreset != nil ? presentationData.strings.ChatListFolder_TitleEdit : presentationData.strings.ChatListFolder_TitleCreate), leftNavigationButton: leftNavigationButton, rightNavigationButton: rightNavigationButton, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back), animateChanges: false)
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: chatListFilterPresetControllerEntries(context: context, presentationData: presentationData, isNewFilter: currentPreset == nil, currentPreset: currentPreset, state: state, includePeers: includePeers, excludePeers: excludePeers, isPremium: isPremium, limit: premiumLimits.maxFolderChatsCount, inviteLinks: sharedLinks, hadLinks: hadLinks), style: .blocks, emptyStateItem: nil, crossfadeState: crossfadeAnimation, animateChanges: !skipStateAnimation)
        skipStateAnimation = false
        
        return (controllerState, (listState, arguments))
    }
    |> afterDisposed {
        actionsDisposable.dispose()
    }
    
    let controller = ChatListFilterPresetController(context: context, state: signal)
    controller.navigationPresentation = .modal
    presentControllerImpl = { [weak controller] c, d in
        controller?.present(c, in: .window(.root), with: d)
    }
    pushControllerImpl = { [weak controller] c in
        controller?.push(c)
    }
    dismissImpl = { [weak controller] in
        let _ = controller?.dismiss()
    }
    focusOnNameImpl = { [weak controller] in
        guard let controller = controller else {
            return
        }
        controller.forEachItemNode { itemNode in
            if let itemNode = itemNode as? ItemListFilterTitleInputItemNode {
                itemNode.focus()
            }
        }
    }
    clearFocusImpl = { [weak controller] in
        guard let controller = controller else {
            return
        }
        controller.view.endEditing(true)
    }
    withController = { [weak controller] f in
        guard let controller = controller else {
            return
        }
        f(controller)
    }
    controller.titleItemNode = { [weak controller] in
        var foundItemNode: ItemListFilterTitleInputItemNode?
        controller?.forEachItemNode { itemNode in
            if let itemNode = itemNode as? ItemListFilterTitleInputItemNode {
                foundItemNode = itemNode
            }
        }
        return foundItemNode
    }
    controller.attemptNavigation = { _ in
        if let attemptNavigationImpl {
            attemptNavigationImpl({ value in
                if value {
                    dismissImpl?()
                }
            })
            return false
        } else {
            return true
        }
    }
    let displaySaveAlert: () -> Void = {
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        presentControllerImpl?(textAlertController(context: context, title: nil, text: presentationData.strings.ChatListFolder_DiscardConfirmation, actions: [
            TextAlertAction(type: .genericAction, title: presentationData.strings.ChatListFolder_DiscardDiscard, action: {
                dismissImpl?()
            }),
            TextAlertAction(type: .defaultAction, title: presentationData.strings.ChatListFilter_SaveAlertActionSave, action: {
                applyImpl?(false, {
                    dismissImpl?()
                })
        })]), nil)
    }
    getControllerImpl = { [weak controller] in
        return controller
    }
    presentInGlobalOverlayImpl = { [weak controller] c in
        if let controller = controller {
            controller.presentInGlobalOverlay(c)
        }
    }
    pushPremiumController = { [weak controller] c in
        if let controller = controller {
            controller.replace(with: c)
        }
    }
    attemptNavigationImpl = { f in
        let _ = (updatedCurrentPreset |> take(1) |> deliverOnMainQueue).start(next: { currentPreset in
            let state = stateValue.with { $0 }
            if let currentPreset = currentPreset, case let .filter(currentId, currentTitle, currentEmoticon, currentData) = currentPreset {
                var currentPresetWithoutPinnedPeers = currentPreset
                
                var currentIncludePeers = ChatListFilterIncludePeers()
                currentIncludePeers.setPeers(currentData.includePeers.peers)
                var currentPresetWithoutPinnedPeersData = currentData
                currentPresetWithoutPinnedPeersData.includePeers = currentIncludePeers
                currentPresetWithoutPinnedPeers = .filter(id: currentId, title: currentTitle, emoticon: currentEmoticon, data: currentPresetWithoutPinnedPeersData)
                
                var includePeers = ChatListFilterIncludePeers()
                includePeers.setPeers(state.additionallyIncludePeers)
                let filter: ChatListFilter = .filter(id: currentPreset.id, title: state.name, emoticon: currentPreset.emoticon, data: ChatListFilterData(isShared: currentPreset.data?.isShared ?? false, hasSharedLinks: currentPreset.data?.hasSharedLinks ?? false, categories: state.includeCategories, excludeMuted: state.excludeMuted, excludeRead: state.excludeRead, excludeArchived: state.excludeArchived, includePeers: includePeers, excludePeers: state.additionallyExcludePeers, color: state.color))
                if currentPresetWithoutPinnedPeers != filter {
                    displaySaveAlert()
                    f(false)
                    return
                }
            } else {
                if currentPreset != nil, state.isComplete {
                    displaySaveAlert()
                    f(false)
                    return
                }
            }
            f(true)
        })
    }
    
    return controller
}

public func openCreateChatListFolderLink(context: AccountContext, folderId: Int32, checkIfExists: Bool, title: ChatFolderTitle, peerIds: [EnginePeer.Id], pushController: @escaping (ViewController) -> Void, presentController: @escaping (ViewController) -> Void, pushPremiumController: @escaping (ViewController) -> Void, completed: @escaping () -> Void, linkUpdated: @escaping (ExportedChatFolderLink?) -> Void) {
    if peerIds.isEmpty {
        completed()
        return
    }
    
    let existingLink: Signal<ExportedChatFolderLink?, NoError>
    if checkIfExists {
        existingLink = combineLatest(
            context.engine.peers.getExportedChatFolderLinks(id: folderId),
            context.engine.data.get(
                EngineDataList(peerIds.map(TelegramEngine.EngineData.Item.Peer.Peer.init(id:)))
            )
        )
        |> map { result, peers -> ExportedChatFolderLink? in
            var enabledPeerIds: [EnginePeer.Id] = []
            for peer in peers {
                if case let .legacyGroup(group) = peer, group.migrationReference != nil {
                    continue
                }
                if let peer, canShareLinkToPeer(peer: peer) {
                    enabledPeerIds.append(peer.id)
                }
            }
            
            guard let result else {
                return nil
            }
            
            for link in result {
                if Set(link.peerIds) == Set(enabledPeerIds) {
                    return link
                }
            }
            
            return nil
        }
    } else {
        existingLink = .single(nil)
    }
    
    let _ = (existingLink
    |> deliverOnMainQueue).start(next: { existingLink in
        if let existingLink {
            completed()
            pushController(folderInviteLinkListController(context: context, filterId: folderId, title: title, allPeerIds: peerIds, currentInvitation: existingLink, linkUpdated: linkUpdated, presentController: { c in
                presentController(c)
            }))
            
            return
        }
        
        let _ = (context.engine.data.get(
            EngineDataList(peerIds.map(TelegramEngine.EngineData.Item.Peer.Peer.init(id:)))
        )
        |> deliverOnMainQueue).start(next: { peers in
            let peers = peers.compactMap({ peer -> EnginePeer? in
                guard let peer else {
                    return nil
                }
                if case let .legacyGroup(group) = peer, group.migrationReference != nil {
                    return nil
                }
                return peer
            })
            if peers.allSatisfy({ !canShareLinkToPeer(peer: $0) }) {
                completed()
                pushController(folderInviteLinkListController(context: context, filterId: folderId, title: title, allPeerIds: peers.map(\.id), currentInvitation: nil, linkUpdated: linkUpdated, presentController: { c in
                    presentController(c)
                }))
            } else {
                var enabledPeerIds: [EnginePeer.Id] = []
                for peer in peers {
                    if canShareLinkToPeer(peer: peer) {
                        enabledPeerIds.append(peer.id)
                    }
                }
                
                let _ = (context.engine.peers.exportChatFolder(filterId: folderId, title: "", peerIds: enabledPeerIds)
                |> deliverOnMainQueue).start(next: { link in
                    completed()
                    linkUpdated(link)
                    
                    pushController(folderInviteLinkListController(context: context, filterId: folderId, title: title, allPeerIds: peers.map(\.id), currentInvitation: link, linkUpdated: linkUpdated, presentController: { c in
                        presentController(c)
                    }))
                }, error: { error in
                    completed()
                    
                    let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                    
                    let text: String
                    switch error {
                    case .generic:
                        text = presentationData.strings.ChatListFilter_CreateLinkUnknownError
                    case let .sharedFolderLimitExceeded(limit, _):
                        let limitController = context.sharedContext.makePremiumLimitController(context: context, subject: .membershipInSharedFolders, count: limit, forceDark: false, cancel: {}, action: {
                            pushPremiumController(PremiumIntroScreen(context: context, source: .membershipInSharedFolders))
                            return true
                        })
                        pushController(limitController)
                        
                        return
                    case let .limitExceeded(limit, _):
                        let limitController = context.sharedContext.makePremiumLimitController(context: context, subject: .linksPerSharedFolder, count: limit, forceDark: false, cancel: {}, action: {
                            pushPremiumController(PremiumIntroScreen(context: context, source: .linksPerSharedFolder))
                            return true
                        })
                        pushController(limitController)
                        
                        return
                    case let .tooManyChannels(limit, _):
                        let limitController = context.sharedContext.makePremiumLimitController(context: context, subject: .linksPerSharedFolder, count: limit, forceDark: false, cancel: {}, action: {
                            pushPremiumController(PremiumIntroScreen(context: context, source: .groupsAndChannels))
                            return true
                        })
                        pushController(limitController)
                        
                        return
                    case let .tooManyChannelsInAccount(limit, _):
                        let limitController = context.sharedContext.makePremiumLimitController(context: context, subject: .channels, count: limit, forceDark: false, cancel: {}, action: {
                            pushPremiumController(PremiumIntroScreen(context: context, source: .groupsAndChannels))
                            return true
                        })
                        pushController(limitController)
                        
                        return
                    case .someUserTooManyChannels:
                        text = presentationData.strings.ChatListFilter_CreateLinkErrorSomeoneHasChannelLimit
                    }
                    presentController(textAlertController(context: context, title: nil, text: text, actions: [TextAlertAction(type: .defaultAction, title: presentationData.strings.Common_OK, action: {})]))
                })
            }
        })
    })
}

private final class InviteLinkContextReferenceContentSource: ContextReferenceContentSource {
    private let controller: ViewController
    private let sourceNode: ContextReferenceContentNode
    
    init(controller: ViewController, sourceNode: ContextReferenceContentNode) {
        self.controller = controller
        self.sourceNode = sourceNode
    }
    
    func transitionInfo() -> ContextControllerReferenceViewInfo? {
        return ContextControllerReferenceViewInfo(referenceView: self.sourceNode.view, contentAreaInScreenSpace: mainWindowScreenBounds)
    }
}

private final class ContextControllerContentSourceImpl: ContextControllerContentSource {
    let controller: ViewController
    weak var sourceNode: ASDisplayNode?
    
    let navigationController: NavigationController? = nil
    
    let passthroughTouches: Bool = true
    
    init(controller: ViewController, sourceNode: ASDisplayNode?) {
        self.controller = controller
        self.sourceNode = sourceNode
    }
    
    func transitionInfo() -> ContextControllerTakeControllerInfo? {
        let sourceNode = self.sourceNode
        return ContextControllerTakeControllerInfo(contentAreaInScreenSpace: CGRect(origin: CGPoint(), size: CGSize(width: 10.0, height: 10.0)), sourceNode: { [weak sourceNode] in
            if let sourceNode = sourceNode {
                return (sourceNode.view, sourceNode.bounds)
            } else {
                return nil
            }
        })
    }
    
    func animatedIn() {
    }
}


// MARK: - Chaigram local folder suggestions
private enum ChaigramPurpose: CaseIterable, Hashable {
    case emby, publicChannels, publicGroups
    case tech, work, study, games, market, media, resources, local, social, news, forum, other
    var title: String {
        switch self {
        case .emby: return "Emby 服"
        case .publicChannels: return "公共频道"
        case .publicGroups: return "公共群组"
        case .tech: return "技术开发"
        case .work: return "工作协作"
        case .study: return "学习"
        case .games: return "游戏"
        case .market: return "交易"
        case .media: return "影音"
        case .resources: return "资源"
        case .local: return "同城生活"
        case .social: return "社交"
        case .news: return "公告资讯"
        case .forum: return "话题群"
        case .other: return "其他"
        }
    }

    // Bound Latin terms by Latin letters/digits, not \b: “AI研究” matches but “daily” does not.
    private static func rule(_ kind: Self, _ han: String, _ latin: String) -> (Self, NSRegularExpression) {
        let pattern = han + "|(?<![a-z0-9])(?:" + latin + ")(?![a-z0-9])"
        return (kind, try! NSRegularExpression(pattern: pattern, options: .caseInsensitive))
    }

    private static let embyPattern = try! NSRegularExpression(
        pattern: #"(?i)(?<![a-z])emby(?:server|media)?(?![a-z])"#)
    private static let rules = [
        rule(.tech, "技[术術]|[开開][发發]|[编編]程|程式設計|程序[员員]|工程[师師]|代[码碼]|[开開]源|算法|人工智[能慧]|科技群|[软軟][件體]|[运運][维維]|[机機]器人|[机機]器[学學][习習]|[数數][据據][库庫]|前端|后端|後端", "swift|ios|android|linux|devs?|developers?|programming|coding|python|rust|java|javascript|github|docker|ai|llm|chatgpt|openai|gpt|flutter|devops"),
        rule(.work, "工作群|工作[组組]|[协協]作|[项項]目|[团團][队隊]|[办辦]公|同事|[会會][议議]|排班|[员員]工|[内內]部群|招聘|求[职職]", "office|work|projects?|coworkers|hiring|jobs|recruiting"),
        rule(.study, "[学學][习習]|[课課]程|[网網][课課]|[备備]考|考研|考[试試]|[学學][术術]|[英日德法][语語]|自[习習]|[读讀][书書]|大[学學]|[留同][学學]|班[级級群]|教育", "study|students?|classroom|university|school|ielts|toefl|learning|courses?"),
        rule(.games, "游[戏戲]|遊戲|[开開]黑|[战戰][队隊]|玩家|手游|手遊|[电電][竞競]|原神|王者[荣榮]耀|魔[兽獸]|我的世界", "games?|gamers?|gaming|steam|minecraft|genshin|dota2?|valorant|esports|nintendo|ps5|xbox"),
        rule(.market, "二手|[闲閒]置|交易|[团團][购購]|[买買][卖賣]|代[购購]|[转轉][让讓]|拼[单單]|收[购購]|折扣|[优優]惠|[币幣]圈|[虚虛][拟擬][币幣]|股票|炒股", "marketplace|trading|deals|shopping|crypto|btc|usdt|web3|nft"),
        rule(.media, "影[视視]|影音|[电電]影|[剧劇]集|追[剧劇]|[动動]漫|番[剧劇]|音[乐樂]|[听聽]歌|播客|[电電][视視][剧劇]|流媒[体體]", "movies?|films?|cinema|music|anime|netflix|plex|spotify|iptv"),
        rule(.resources, "[资資]源|[网網][盘盤]|[云雲][盘盤]|下[载載]|分享站|[资資]料[库庫]|[电電]子[书書]|素材|[图圖][库庫]|[种種]子站", "resources?|downloads?|torrents?|ebooks?|warez"),
        rule(.local, "同城|本地生活|社[区區]生活|[邻鄰]里|[业業]主|小[区區]|租房|[找租]屋|拼[车車]|出行|旅行|旅游|旅遊|美食|[宠寵]物|[户戶]外|健身|跑步|[骑騎]行", "local|housing|rentals?|travel|foodies?|fitness|hiking"),
        rule(.news, "公告|通知群|官方通知|通知发布|消息推送|[资資][讯訊]|新[闻聞]|快[讯訊]|播[报報]|通告|[发發]布群", "announcements?|notices?|news|updates"),
        rule(.social, "交友|[闲閒]聊|聊天群|水群|[灌吹]水|相[亲親]|家庭群|家族|[亲親]友|茶[话話][会會]|[联聯][谊誼]|粉[丝絲]群", "social|friends?|family|hangout|dating")
    ]
    // A bot used for admission, a cross-promotion link or a prohibited activity
    // describes moderation, not the group's purpose. Keep the next clause.
    private static let noise = try! NSRegularExpression(pattern:
        #"(?i)(?:https?://|t\.me/|www\.)\S+|(?<!\w)@[a-z0-9_]{4,}|(?:禁止|[严嚴]禁|不得|[谢謝][绝絕]|[请請]勿|[勿禁]发|不提供|不支持|不涉及|并非|不是|\bno\s+)[^，,。；;！!\n]{0,100}|非\s*(?:emby|[游遊][戏戲]|交易|广告)|(?:入群|[入进進]群[验驗][证證]|[验驗][证證]|[审審]核|管理|客服|[联聯][系繫]|[公通]告|防[诈詐]|[广廣]告|[签簽]到)\s*(?:用|使用|[请請]用|[请請][找向])?\s*(?:[机機]器人|bot)\s*(?:[验驗][证證]|[审審]核)?|(?:[机機]器人|bot)\s*(?:[验驗][证證]|[审審]核|[进進入]群|防[诈詐]|管理群)|(?:[关關]注|加入|[关關][联聯]|友[链鏈]|合作|[导導]航|投稿|客服|[广廣]告|[讨討][论論]群|[频頻]道地址)\s*[:：][^，,。；;\n]*"#)
    fileprivate static func cleaned(_ text: String, limit: Int) -> String {
        let part = String(text.prefix(limit))
        return noise.stringByReplacingMatches(in: part, range: NSRange(part.startIndex..., in: part),
                                              withTemplate: " ").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // Intent often disambiguates two subjects: recruiting developers is work,
    // sharing movie downloads is distribution, not a film discussion.
    private static let intent: [(Self, NSRegularExpression)] = [
        rule(.work, "招聘|内推|求职|求職|岗位投递|职位发布|投简历|工作安排|应聘|面试通知", "recruiting|hiring|careers|vacancies"),
        rule(.local, "找室友|[合转招]租|房源|房屋出租|租房|小区业主|社区服务", "housing|roommates?|rentals?"),
        rule(.study, "备考|考研|真题|课程答疑|刷题|学习打卡|自习室|四六级", "exam prep|ielts|toefl"),
        rule(.resources, "[网網][盘盤]|[云雲][盘盤]|[资資]源(?:分享|合集|下[载載])|文件分享|磁力[链鏈]|字幕[组組]", "torrents?|ebooks?|file sharing"),
        rule(.games, "开黑|组队上分|联机对战|副本组队|战队招募|游戏攻略", "matchmaking|esports"),
        rule(.tech, "开源项目|开源软件|接口调试|编译报错|软件开发|软路由|容器部署|编程语言|代码仓库|服务器运维", "open source|kubernetes|xcode|gitlab"),
        rule(.market, "二手|闲置转让|拼团|优惠券|出售|求购|交易担保", "marketplace|coupons?|deals"),
        rule(.media, "影评|影迷|追剧|歌单推荐|追番|影院|观影|新番", "jellyfin|plex|cinema")
    ]

    fileprivate static var matchPatterns: [(ChaigramPurpose, NSRegularExpression)] {
        [(.emby, embyPattern)] + intent + rules
    }

    static func classify(title: String, description: String, topics: [String], isForum: Bool,
                         isChannel: Bool = false) -> Self {
        assessment(title: title, description: description, topics: topics, isForum: isForum,
                   isChannel: isChannel).purpose
    }

    fileprivate static func assessment(title: String, description: String, topics: [String],
                                       isForum: Bool, isChannel: Bool) -> (purpose: Self, conflict: Bool) {
        let name = cleaned(title, limit: 160)
        let about = cleaned(description, limit: 1024)
        let sections = topics.prefix(12).map { cleaned($0, limit: 64) }.joined(separator: "\n")
        let fields = [name, about, sections]
        let ranges = fields.map { NSRange($0.startIndex..., in: $0) }
        func hits(_ regex: NSRegularExpression, _ i: Int) -> Int {
            guard !fields[i].isEmpty else { return 0 }
            // Repetition of a term is not independent confirmation.
            let matches = regex.matches(in: fields[i], range: ranges[i])
            return min(2, Set(matches.compactMap { match -> String? in
                guard let range = Range(match.range, in: fields[i]) else { return nil }
                return fields[i][range].lowercased()
            }).count)
        }
        // A single incidental forum topic is not an Emby service.
        if hits(embyPattern, 0) > 0 || hits(embyPattern, 1) > 0 { return (.emby, false) }
        let unknown: Self = isForum ? .forum : .other
        var scores = [Self: Int]()
        for (kind, expression) in rules {
            let n = hits(expression, 0), d = hits(expression, 1)
            let generic = kind == .social || kind == .news
            let nameScore = n == 0 ? 0 : (generic ? 3 : 8) + n
            let detail = d == 0 ? 0 : (generic ? 1 : 3) + d * 2
            let topic = generic ? 0 : hits(expression, 2) * 2
            var score = nameScore + detail + topic
            if score > 0 && kind == .news && isChannel { score += 1 }
            if score > 0 { scores[kind] = score }
        }
        for (kind, expression) in intent {
            let n = hits(expression, 0), d = hits(expression, 1)
            let weight = (n > 0 ? 10 : 0) + (d > 0 ? 6 : 0) + hits(expression, 2) * 2
            if weight > 0 { scores[kind, default: 0] += weight }
        }
        let ranked = scores.sorted { $0.value > $1.value }
        guard let best = ranked.first else { return (unknown, false) }
        if let next = ranked.dropFirst().first, best.value - next.value < 2 {
            return (unknown, true)
        }
        return (best.key, false)
    }


}

private struct ChaigramSuggestion: Equatable {
    let title: String
    let ids: [EnginePeer.Id]
    let total: Int
}

private struct ChaigramCandidate {
    let id: EnginePeer.Id
    let title: String
    let isChannel: Bool
    let isForum: Bool
    let isPublic: Bool

    init?(_ peer: EnginePeer) {
        self.id = peer.id
        switch peer {
        case let .channel(channel):
            guard channel.participationStatus == .member && !channel.isMonoForum else { return nil }
            self.title = channel.title
            if case .broadcast = channel.info { self.isChannel = true } else { self.isChannel = false }
            self.isForum = channel.isForum
            self.isPublic = !(channel.addressName ?? "").isEmpty
        case let .legacyGroup(group):
            guard group.membership == .Member && group.migrationReference == nil else { return nil }
            self.title = group.title
            self.isChannel = false
            self.isForum = false
            self.isPublic = false
        default:
            return nil
        }
    }
}

private func chaigramGroupCandidates(_ peers: [ChaigramCandidate], about: [EnginePeer.Id: EnginePeerCachedInfoItem<String?>], limit: Int) -> [ChaigramSuggestion] {
    guard limit > 0 else { return [] }
    var seen = Set<EnginePeer.Id>()
    var groups: [ChaigramPurpose: [EnginePeer.Id]] = [:]
    for peer in peers where seen.insert(peer.id).inserted {
        let description: String
        if case let .known(text)? = about[peer.id] { description = text ?? "" } else { description = "" }
        let purpose = ChaigramPurpose.classify(title: peer.title, description: description, topics: [], isForum: peer.isForum, isChannel: peer.isChannel)
        groups[purpose, default: []].append(peer.id)
        if peer.isPublic {
            groups[peer.isChannel ? .publicChannels : .publicGroups, default: []].append(peer.id)
        }
    }
    return ChaigramPurpose.allCases.compactMap { purpose in
        guard let ids = groups[purpose], !ids.isEmpty else { return nil }
        return ChaigramSuggestion(title: purpose.title, ids: Array(ids.prefix(limit)), total: ids.count)
    }
}

// Only the local primary chat list and already cached descriptions; no message text or server lookup.
private func chaigramSuggestFolders(_ context: AccountContext) -> Signal<[ChaigramSuggestion], NoError> {
    return combineLatest(
        context.engine.messages.chatList(group: .root, count: 512) |> take(1),
        context.engine.data.get(
            TelegramEngine.EngineData.Item.Peer.Peer(id: context.account.peerId),
            TelegramEngine.EngineData.Item.Configuration.UserLimits(isPremium: false),
            TelegramEngine.EngineData.Item.Configuration.UserLimits(isPremium: true)
        )
    )
    |> take(1)
    |> mapToSignal { list, limits -> Signal<[ChaigramSuggestion], NoError> in
        let cap = Int((limits.0?.isPremium ?? false) ? limits.2.maxFolderChatsCount : limits.1.maxFolderChatsCount)
        let candidates = list.items.reversed().compactMap { item -> ChaigramCandidate? in
            guard let peer = item.renderedPeer.peer else { return nil }
            return ChaigramCandidate(peer)
        }
        guard !candidates.isEmpty else { return .single([]) }
        return context.engine.data.get(
            EngineDataMap(candidates.map { TelegramEngine.EngineData.Item.Peer.AboutText(id: $0.id) })
        )
        |> deliverOn(Queue.concurrentDefaultQueue())
        |> map { descriptions in
            return chaigramGroupCandidates(candidates, about: descriptions, limit: cap)
        }
    }
}

private struct ChaigramPreview: Encodable {
    let title: String
    let about: String

    static let labels = ChaigramPurpose.allCases.filter { $0 != .publicChannels && $0 != .publicGroups }.map { $0.title }

    static func clean(_ input: String, limit: Int) -> String {
        let text = String(input.prefix(1024)).components(separatedBy: .controlCharacters).joined(separator: " ")
        let clean = text.replacingOccurrences(of: #"(?i)(?:https?://|www\.|t\.me/|tg://)\S+|[^\s]*@[^\s]*|\+?\d[\d\s.()-]{4,}\d|[\x{202A}-\x{202E}\x{2066}-\x{2069}]"#, with: " ", options: .regularExpression)
        return String(clean.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ").prefix(limit))
    }

    static func suggestions(_ response: String, ids: [EnginePeer.Id]) -> [ChaigramSuggestion]? {
        guard response.utf8.count <= 2048, (1...4).contains(ids.count), Set(ids).count == ids.count,
              let result = try? JSONDecoder().decode([String].self, from: Data(response.utf8)),
              result.count == ids.count, result.allSatisfy({ labels.contains($0) }) else { return nil }
        return labels.compactMap { title in
            let peers = zip(ids, result).compactMap { $0.1 == title ? $0.0 : nil }
            return peers.isEmpty ? nil : ChaigramSuggestion(title: title, ids: peers, total: peers.count)
        }
    }
}

private func chaigramSummaryProvider() -> RGLLMTranslationConfiguration? {
    let settings = RGSimpleSettings.shared
    guard settings.messageSummaryEnabled, let format = RGLLMAPIFormat(rawValue: settings.summaryLLMAPIFormat) else { return nil }
    let configuration = RGLLMTranslationConfiguration(format: format, baseURL: settings.summaryLLMBaseURL, endpoint: settings.summaryLLMEndpoint, apiKey: settings.summaryLLMAPIKey, model: settings.summaryLLMModel, prompt: "", temperature: 0)
    guard !configuration.model.isEmpty, let url = configuration.translationURL, url.scheme?.lowercased() == "https", url.host != nil, url.user == nil, url.password == nil else { return nil }
    return configuration
}
