import { Audio } from "/core/ui/audio-base/audio-support.js";
import { UpdateFromOperationResult } from "/core/ui/components/fxs-activatable.js";
import { InputEngineEventName } from "/core/ui/input/input-support.js";
import { Navigation } from "/core/ui/input/navigation-support.js";
import { Icon } from "/core/ui/utilities/utilities-image.js";
import { MustGetElement } from "/core/ui/utilities/utilities-dom.js";
import { FocusManager } from "/core/ui-next/services/focus-manager.js";
import DiplomacyManager, {
	DiplomacyInputPanel,
} from "/base-standard/ui/diplomacy/diplomacy-manager.js";

const CONTROL_NAME = "screen-sow-discord-target-select";
const AVAILABILITY_CHANGED_EVENT = "sow-discord-availability-changed";

function relationshipPresentation(target, partner) {
	const diplomacy = target?.Diplomacy;
	if (!diplomacy || !partner) {
		return null;
	}

	if (diplomacy.hasAllied(partner.id)) {
		return {
			icon: "PLAYER_RELATIONSHIP_ALLIANCE",
			label: Locale.compose("LOC_PLAYER_RELATIONSHIP_ALLIANCE"),
		};
	}

	switch (diplomacy.getRelationshipEnum(partner.id)) {
		case DiplomacyPlayerRelationships.PLAYER_RELATIONSHIP_HOSTILE:
			return {
				icon: "PLAYER_RELATIONSHIP_HOSTILE",
				label: Locale.compose("LOC_PLAYER_RELATIONSHIP_HOSTILE"),
			};
		case DiplomacyPlayerRelationships.PLAYER_RELATIONSHIP_UNFRIENDLY:
			return {
				icon: "PLAYER_RELATIONSHIP_UNFRIENDLY",
				label: Locale.compose("LOC_PLAYER_RELATIONSHIP_UNFRIENDLY"),
			};
		case DiplomacyPlayerRelationships.PLAYER_RELATIONSHIP_NEUTRAL:
			return {
				icon: "PLAYER_RELATIONSHIP_NEUTRAL",
				label: Locale.compose("LOC_PLAYER_RELATIONSHIP_NEUTRAL"),
			};
		case DiplomacyPlayerRelationships.PLAYER_RELATIONSHIP_FRIENDLY:
			return {
				icon: "PLAYER_RELATIONSHIP_FRIENDLY",
				label: Locale.compose("LOC_PLAYER_RELATIONSHIP_FRIENDLY"),
			};
		case DiplomacyPlayerRelationships.PLAYER_RELATIONSHIP_HELPFUL:
			return {
				icon: "PLAYER_RELATIONSHIP_HELPFUL",
				label: Locale.compose("LOC_PLAYER_RELATIONSHIP_HELPFUL"),
			};
		default:
			return null;
	}
}

function snapshotOption(option) {
	const partnerID = Number(option?.partnerID);
	const cost = Number(option?.cost);
	const project = option?.project;
	if (
		!Number.isInteger(partnerID) ||
		!Number.isFinite(cost) ||
		cost < 0 ||
		project?.actionType === undefined ||
		project?.operationType === undefined
	) {
		return null;
	}

	return {
		actionType: project.actionType,
		actionTypeName: project.actionTypeName,
		cost,
		costTier: option.costTier,
		operationType: project.operationType,
		partnerID,
		partnerName: option.partnerName,
		project,
	};
}

function operationArguments(targetPlayerID, candidate) {
	return {
		Amount: 1,
		ID: targetPlayerID,
		Player1: GameContext.localPlayerID,
		Player2: targetPlayerID,
		Type: candidate.actionType,
	};
}

function clearChildren(element) {
	while (element.firstChild) {
		element.removeChild(element.firstChild);
	}
}

class SowDiscordTargetSelectScreen extends DiplomacyInputPanel {
	availabilityChangedListener = this.onAvailabilityChanged.bind(this);
	confirmButton = null;
	engineInputListener = this.onEngineInput.bind(this);
	isClosing = false;
	lastSelectedRow = null;
	optionsContainer = null;
	prevFocus = null;
	selectedCandidate = null;
	statusElement = null;
	targetPlayerID = PlayerIds.NO_PLAYER;

	onAttach() {
		this.isClosing = false;
		this.prevFocus = FocusManager.get().currentFocus();
		this.enableOpenSound = true;
		this.enableCloseSound = true;
		this.Root.setAttribute("data-audio-group-ref", "diplomacy-target-select-panel");
		super.onAttach();
		this.render();
		this.Root.addEventListener(InputEngineEventName, this.engineInputListener);
		window.addEventListener(AVAILABILITY_CHANGED_EVENT, this.availabilityChangedListener);

		const aggregate = DiplomacyManager.selectedProjectData;
		const targetPlayerID = Number(aggregate?.__sowDiscordTargetPlayerID);
		if (Number.isInteger(targetPlayerID)) {
			this.targetPlayerID = targetPlayerID;
			const freshAggregate = this.refreshAggregate();
			this.renderOptions(freshAggregate?.__sowDiscordOptions);
		} else {
			this.showStatus("LOC_SOW_DISCORD_NO_TARGETS");
		}
	}

	onDetach() {
		this.isClosing = true;
		this.Root.removeEventListener(InputEngineEventName, this.engineInputListener);
		window.removeEventListener(AVAILABILITY_CHANGED_EVENT, this.availabilityChangedListener);
		waitForLayout(() => {
			if (this.prevFocus instanceof HTMLElement && Navigation.isFocusable(this.prevFocus)) {
				FocusManager.get().setFocus(this.prevFocus);
			}
		});
		super.onDetach();
	}

	render() {
		this.Root.innerHTML = `
			<fxs-subsystem-frame class="w-144 h-174 items-center" box-style="b2" headerimage="">
				<fxs-header
					data-slot="header"
					class="uppercase"
					title="LOC_DIPLOMACY_SELECT_TARGET"
				></fxs-header>
				<div
					class="sow-discord-target-select__status hidden px-5 pb-2 text-center font-body text-sm text-accent-2"
				></div>
				<fxs-scrollable class="w-full flex-auto" handle-gamepad-pan="true" attached-scrollbar="true">
					<fxs-vslot
						class="sow-discord-target-select__options w-full px-4 pr-7 pb-2"
						disable-focus-allowed="true"
					></fxs-vslot>
				</fxs-scrollable>
				<div class="mb-3 mt-2">
					<fxs-hero-button
						class="sow-discord-target-select__confirm"
						caption="LOC_OPTIONS_CONFIRM"
						disabled="true"
					></fxs-hero-button>
				</div>
			</fxs-subsystem-frame>
		`;

		const subsystemPanel = MustGetElement("fxs-subsystem-frame", this.Root);
		subsystemPanel.addEventListener("subsystem-frame-close", () => this.closePicker());
		this.optionsContainer = MustGetElement(
			".sow-discord-target-select__options",
			this.Root
		);
		this.statusElement = MustGetElement(".sow-discord-target-select__status", this.Root);
		this.confirmButton = MustGetElement(".sow-discord-target-select__confirm", this.Root);
		this.confirmButton.setAttribute("data-audio-activate-ref", "none");
		this.confirmButton.addEventListener("action-activate", () => this.confirmSelection());
	}

	renderOptions(options) {
		if (!this.optionsContainer || !this.confirmButton) {
			return;
		}

		clearChildren(this.optionsContainer);
		this.selectedCandidate = null;
		this.lastSelectedRow = null;
		this.clearConfirmFailure();
		this.confirmButton.setAttribute("disabled", "true");

		const candidates = (Array.isArray(options) ? options : [])
			.map(snapshotOption)
			.filter((candidate) => candidate !== null)
			.sort((left, right) =>
				String(left.partnerName).localeCompare(String(right.partnerName))
			);

		if (candidates.length === 0) {
			this.showStatus("LOC_SOW_DISCORD_NO_TARGETS");
			return;
		}

		this.hideStatus();
		for (const candidate of candidates) {
			const row = this.createCandidateRow(candidate);
			if (row) {
				this.optionsContainer.appendChild(row);
			}
		}

		if (this.optionsContainer.children.length === 0) {
			this.showStatus("LOC_SOW_DISCORD_NO_TARGETS");
		}
	}

	createCandidateRow(candidate) {
		const target = Players.get(this.targetPlayerID);
		const partner = Players.get(candidate.partnerID);
		const relationship = relationshipPresentation(target, partner);
		if (!target?.Diplomacy || !partner?.isMajor || !relationship) {
			return null;
		}

		const row = document.createElement("chooser-item");
		row.classList.add(
			"sow-discord-target-select__option",
			"chooser-item_unlocked",
			"min-h-22",
			"w-full",
			"mb-2",
			"flex",
			"flex-row",
			"items-center"
		);
		row.setAttribute("tabindex", "-1");
		row.setAttribute("data-audio-group-ref", "leader-target-button");

		const portrait = document.createElement("div");
		portrait.classList.add(
			"panel-diplomacy-actions__ongoing-action-portrait",
			"pointer-events-auto",
			"relative",
			"mx-2"
		);
		const portraitBackground = document.createElement("div");
		portraitBackground.classList.add("panel-diplomacy-actions__ongoing-actions-portrait-bg");
		portrait.appendChild(portraitBackground);
		const portraitBackgroundInner = document.createElement("div");
		portraitBackgroundInner.classList.add(
			"panel-diplomacy-actions__ongoing-actions-portrait-bg-inner"
		);
		portrait.appendChild(portraitBackgroundInner);
		const portraitImage = document.createElement("div");
		portraitImage.classList.add("panel-diplomacy-actions__ongoing-actions-portrait-image");
		portraitImage.style.backgroundImage = `url(${Icon.getPlayerLeaderIcon(candidate.partnerID)})`;
		portrait.appendChild(portraitImage);
		portrait.setAttribute("data-tooltip-content", candidate.partnerName);
		row.appendChild(portrait);

		const relationshipIcon = document.createElement("img");
		relationshipIcon.classList.add("size-9", "ml-1", "mr-2", "self-center");
		relationshipIcon.src = UI.getIcon(relationship.icon, "PLAYER_RELATIONSHIP");

		const labels = document.createElement("div");
		labels.classList.add("flex", "flex-auto", "flex-col", "justify-center", "py-2");
		const leaderName = document.createElement("div");
		leaderName.classList.add("font-title", "text-sm", "text-secondary-1");
		leaderName.innerHTML = candidate.partnerName;
		labels.appendChild(leaderName);
		const relationshipRow = document.createElement("div");
		relationshipRow.classList.add("flex", "flex-row", "items-center");
		relationshipRow.appendChild(relationshipIcon);
		const relationshipLabel = document.createElement("div");
		relationshipLabel.classList.add("font-body", "text-xs", "text-accent-2");
		relationshipLabel.innerHTML = Locale.stylize(
			"LOC_SOW_DISCORD_TARGET_RELATIONSHIP",
			relationship.label
		);
		relationshipRow.appendChild(relationshipLabel);
		labels.appendChild(relationshipRow);
		row.appendChild(labels);

		const cost = document.createElement("div");
		cost.classList.add("font-body", "text-sm", "mr-4", "ml-2", "self-center");
		cost.innerHTML = Locale.stylize(`${candidate.cost}[icon:YIELD_DIPLOMACY]`);
		row.appendChild(cost);

		const canStart = Game.PlayerOperations.canStart(
			GameContext.localPlayerID,
			candidate.operationType,
			operationArguments(this.targetPlayerID, candidate),
			false
		);
		if (!canStart.Success) {
			row.setAttribute("disabled", "true");
			UpdateFromOperationResult(row, canStart);
			return row;
		}

		row.addEventListener("action-activate", () => {
			if (this.lastSelectedRow) {
				this.lastSelectedRow.setAttribute("selected", "false");
			}
			this.selectedCandidate = candidate;
			this.lastSelectedRow = row;
			row.setAttribute("selected", "true");
			this.clearConfirmFailure();
			this.confirmButton?.setAttribute("disabled", "false");
			if (this.optionsContainer) {
				FocusManager.get().setFocus(this.optionsContainer);
			}
		});

		return row;
	}

	clearConfirmFailure() {
		this.confirmButton?.classList.remove("disabled");
		this.confirmButton?.removeAttribute("data-tooltip-content");
	}

	refreshAggregate() {
		DiplomacyManager.queryAvailableProjectData(this.targetPlayerID);
		const aggregate = DiplomacyManager.availableEspionage.find(
			(project) =>
				project.__sowDiscordTargetPlayerID === this.targetPlayerID &&
				Array.isArray(project.__sowDiscordOptions)
		);
		DiplomacyManager._selectedProjectData = aggregate ?? null;
		return aggregate;
	}

	onAvailabilityChanged() {
		if (this.isClosing || this.targetPlayerID === PlayerIds.NO_PLAYER) {
			return;
		}

		const freshAggregate = this.refreshAggregate();
		const freshOptions = Array.isArray(freshAggregate?.__sowDiscordOptions)
			? freshAggregate.__sowDiscordOptions
			: [];
		this.renderOptions(freshOptions);
		this.showStatus(
			freshOptions.length > 0
				? "LOC_SOW_DISCORD_TARGETS_CHANGED"
				: "LOC_SOW_DISCORD_NO_TARGETS"
		);
		waitForLayout(() => {
			if (!this.isClosing && this.Root.isConnected) {
				this.onReceiveFocus();
			}
		});
	}

	closePicker() {
		this.isClosing = true;
		this.close();
	}

	confirmSelection() {
		const selected = this.selectedCandidate;
		if (!selected || this.targetPlayerID === PlayerIds.NO_PLAYER) {
			return;
		}

		const freshAggregate = this.refreshAggregate();

		const freshOptions = Array.isArray(freshAggregate?.__sowDiscordOptions)
			? freshAggregate.__sowDiscordOptions
			: [];
		const fresh = freshOptions
			.map(snapshotOption)
			.find((candidate) => candidate?.partnerID === selected.partnerID);

		if (
			!fresh ||
			fresh.actionType !== selected.actionType ||
			fresh.actionTypeName !== selected.actionTypeName ||
			fresh.cost !== selected.cost ||
			fresh.costTier !== selected.costTier
		) {
			this.renderOptions(freshOptions);
			this.showStatus(
				freshOptions.length > 0
					? "LOC_SOW_DISCORD_TARGETS_CHANGED"
					: "LOC_SOW_DISCORD_NO_TARGETS"
			);
			return;
		}

		const args = operationArguments(this.targetPlayerID, fresh);
		const result = Game.PlayerOperations.canStart(
			GameContext.localPlayerID,
			fresh.operationType,
			args,
			false
		);
		if (!result.Success) {
			this.confirmButton?.setAttribute("disabled", "true");
			if (this.confirmButton) {
				UpdateFromOperationResult(this.confirmButton, result);
			}
			return;
		}

		const soundTuple = DiplomacyManager.getAudioIdForDiploAction(fresh.project);
		Audio.playSound(soundTuple[1], "audio-diplo-project-reaction");
		this.isClosing = true;
		Game.PlayerOperations.sendRequest(
			GameContext.localPlayerID,
			fresh.operationType,
			args
		);
		this.close();
	}

	showStatus(localizationTag) {
		if (!this.statusElement) {
			return;
		}
		this.statusElement.innerHTML = Locale.compose(localizationTag);
		this.statusElement.classList.remove("hidden");
	}

	hideStatus() {
		this.statusElement?.classList.add("hidden");
	}

	handleInput(inputEvent) {
		if (inputEvent.detail.name === "cancel") {
			this.closePicker();
		}
		return false;
	}

	onEngineInput(inputEvent) {
		switch (inputEvent.detail.name) {
			case "keyboard-escape":
			case "sys-menu":
				this.closePicker();
				inputEvent.stopPropagation();
				inputEvent.preventDefault();
				return false;
			default:
				return true;
		}
	}

	onReceiveFocus() {
		const element = Navigation.getFirstFocusableElement(this.Root, {
			isDisableFocusAllowed: true,
			direction: InputNavigationAction.NONE,
		});
		if (element) {
			FocusManager.get().setFocus(element);
		}
	}
}

Controls.define(CONTROL_NAME, {
	createInstance: SowDiscordTargetSelectScreen,
	description: "Sow Discord target selection screen.",
	classNames: ["screen-diplomacy-target-select", CONTROL_NAME],
});
