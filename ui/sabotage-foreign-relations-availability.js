import ContextManager from "/core/ui/context-manager/context-manager.js";
import DiplomacyManager from "/base-standard/ui/diplomacy/diplomacy-manager.js";

const ACTION_PREFIX = "DIPLOMACY_ACTION_SABOTAGE_FOREIGN_RELATIONS_TARGET_";
const AVAILABILITY_CHANGED_EVENT = "sabotage-foreign-relations-availability-changed";
const PARTNER_MARKER = "_PARTNER_";
const COST_MARKER = "_COST_";
const COST_TIERS = Object.freeze({
	HOSTILE: 90,
	UNFRIENDLY: 120,
	NEUTRAL: 150,
	FRIENDLY: 210,
	HELPFUL: 280,
	ALLIED: 390,
});

function encodedAction(project) {
	if (!project.actionTypeName?.startsWith(ACTION_PREFIX)) {
		return null;
	}

	const encodedPair = project.actionTypeName.slice(ACTION_PREFIX.length);
	const partnerIndex = encodedPair.indexOf(PARTNER_MARKER);
	const costIndex = encodedPair.lastIndexOf(COST_MARKER);
	if (partnerIndex < 1 || costIndex <= partnerIndex + PARTNER_MARKER.length) {
		return null;
	}

	const costTier = encodedPair.slice(costIndex + COST_MARKER.length);
	if (COST_TIERS[costTier] === undefined) {
		return null;
	}

	return {
		targetLeaderType: encodedPair.slice(0, partnerIndex),
		partnerLeaderType: encodedPair.slice(partnerIndex + PARTNER_MARKER.length, costIndex),
		costTier,
	};
}

function pairKey(encoded) {
	return [encoded.targetLeaderType, encoded.partnerLeaderType].sort().join(":");
}

function activePairKeys(localPlayerID) {
	const activePairs = new Set();
	for (const event of Game.Diplomacy.getPlayerEvents(localPlayerID) ?? []) {
		const encoded = encodedAction(event);
		if (encoded) {
			activePairs.add(pairKey(encoded));
		}
	}
	return activePairs;
}

function relationshipCostTier(target, partner) {
	const diplomacy = target.Diplomacy;
	if (!diplomacy || diplomacy.isAtWarWith(partner.id)) {
		return null;
	}

	if (diplomacy.hasAllied(partner.id)) {
		return "ALLIED";
	}

	switch (diplomacy.getRelationshipEnum(partner.id)) {
		case DiplomacyPlayerRelationships.PLAYER_RELATIONSHIP_HOSTILE:
			return "HOSTILE";
		case DiplomacyPlayerRelationships.PLAYER_RELATIONSHIP_UNFRIENDLY:
			return "UNFRIENDLY";
		case DiplomacyPlayerRelationships.PLAYER_RELATIONSHIP_NEUTRAL:
			return "NEUTRAL";
		case DiplomacyPlayerRelationships.PLAYER_RELATIONSHIP_FRIENDLY:
			return "FRIENDLY";
		case DiplomacyPlayerRelationships.PLAYER_RELATIONSHIP_HELPFUL:
			return "HELPFUL";
		default:
			return null;
	}
}

function partnerDisplayName(partner) {
	const leader = partner ? GameInfo.Leaders.lookup(partner.leaderType) : null;
	return leader ? Locale.compose(leader.Name) : Locale.compose("LOC_DIPLOMACY_UNKNOWN_LEADER");
}

function playerIDsByLeaderType() {
	const playerIDs = new Map();
	for (const playerID of Players.getAliveMajorIds()) {
		const leaderType = Configuration.getPlayer(playerID)?.leaderTypeName;
		if (!leaderType) {
			continue;
		}

		const matchingIDs = playerIDs.get(leaderType) ?? [];
		matchingIDs.push(playerID);
		playerIDs.set(leaderType, matchingIDs);
	}
	return playerIDs;
}

function authoritativeProjectCost(project, selectedTargetID) {
	const target = project.targetList1?.find((candidate) => candidate.targetID === selectedTargetID);
	return Number.isFinite(target?.costYieldD) && target.costYieldD >= 0 ? target.costYieldD : null;
}

function eligibleOption(project, selectedTargetID, activePairs, leaderPlayerIDs) {
	const encoded = encodedAction(project);
	const localPlayerID = GameContext.localPlayerID;
	const localPlayer = Players.get(localPlayerID);
	const selectedTarget = Players.get(selectedTargetID);

	if (
		!encoded ||
		!localPlayer?.Diplomacy ||
		!selectedTarget?.isMajor ||
		!selectedTarget.Diplomacy ||
		selectedTargetID === localPlayerID ||
		activePairs.has(pairKey(encoded))
	) {
		return null;
	}

	const matchingTargets = leaderPlayerIDs.get(encoded.targetLeaderType) ?? [];
	const matchingPartners = leaderPlayerIDs.get(encoded.partnerLeaderType) ?? [];
	if (
		matchingTargets.length !== 1 ||
		matchingTargets[0] !== selectedTargetID ||
		matchingPartners.length !== 1
	) {
		return null;
	}

	const partner = Players.get(matchingPartners[0]);
	if (
		!partner?.isMajor ||
		partner.id === localPlayerID ||
		partner.id === selectedTargetID ||
		!localPlayer.Diplomacy.hasMet(selectedTargetID) ||
		!localPlayer.Diplomacy.hasMet(partner.id) ||
		!selectedTarget.Diplomacy.hasMet(partner.id) ||
		relationshipCostTier(selectedTarget, partner) !== encoded.costTier
	) {
		return null;
	}

	const cost = authoritativeProjectCost(project, selectedTargetID);
	if (cost === null || cost !== COST_TIERS[encoded.costTier]) {
		return null;
	}

	return {
		project,
		partnerID: partner.id,
		partnerName: partnerDisplayName(partner),
		cost,
		costTier: encoded.costTier,
	};
}

function aggregateSabotageForeignRelationsProjects(projects, selectedTargetID) {
	const activePairs = activePairKeys(GameContext.localPlayerID);
	const leaderPlayerIDs = playerIDsByLeaderType();
	const retainedProjects = [];
	const optionsByPartner = new Map();
	const duplicatePartnerIDs = new Set();
	let insertionIndex = -1;

	for (const project of projects) {
		if (!project.actionTypeName?.startsWith(ACTION_PREFIX)) {
			retainedProjects.push(project);
			continue;
		}

		if (insertionIndex < 0) {
			insertionIndex = retainedProjects.length;
		}

		const option = eligibleOption(project, selectedTargetID, activePairs, leaderPlayerIDs);
		if (!option) {
			continue;
		}

		if (optionsByPartner.has(option.partnerID)) {
			duplicatePartnerIDs.add(option.partnerID);
			continue;
		}
		optionsByPartner.set(option.partnerID, option);
	}

	for (const partnerID of duplicatePartnerIDs) {
		optionsByPartner.delete(partnerID);
	}

	const options = [...optionsByPartner.values()].sort(
		(left, right) => left.partnerName.localeCompare(right.partnerName) || left.partnerID - right.partnerID
	);
	if (options.length === 0) {
		return retainedProjects;
	}

	const representative = options[0].project;
	const aggregate = {
		...representative,
		actionDisplayName: "LOC_DIPLOMACY_SABOTAGE_FOREIGN_RELATIONS_NAME",
		projectDescription: "LOC_DIPLOMACY_SABOTAGE_FOREIGN_RELATIONS_DESCRIPTION",
		projectStatus: DiplomacyProjectStatus.PROJECT_AVAILABLE,
		targetList2: options.map((option) => ({
			parameterName: "Player3",
			targetID: option.partnerID,
			targetName: option.partnerName,
			costYieldD: option.cost,
		})),
		__sabotageForeignRelationsOptions: options,
		__sabotageForeignRelationsTargetPlayerID: selectedTargetID,
	};

	retainedProjects.splice(Math.max(0, insertionIndex), 0, aggregate);
	return retainedProjects;
}

function refreshSelectedLeaderForThirdPartyChange(eventData) {
	const selectedPlayerID = DiplomacyManager.selectedPlayerID;
	if (selectedPlayerID === PlayerIds.NO_PLAYER) {
		return;
	}

	const changedPlayers = [
		eventData?.player1,
		eventData?.player2,
		eventData?.actingPlayer,
		eventData?.reactingPlayer,
		eventData?.initialPlayer,
		eventData?.targetPlayer,
	];
	if (changedPlayers.includes(selectedPlayerID)) {
		window.dispatchEvent(new CustomEvent(AVAILABILITY_CHANGED_EVENT));
	}
}

function refreshForLocalInfluenceChange(eventData) {
	if (
		DiplomacyManager.selectedPlayerID !== PlayerIds.NO_PLAYER &&
		eventData?.player === GameContext.localPlayerID
	) {
		window.dispatchEvent(new CustomEvent(AVAILABILITY_CHANGED_EVENT));
	}
}

function refreshVisibleActionsPanel() {
	const panel = document.querySelector("panel-other-player-diplomacy-actions")?._component;
	if (!panel?.initialLoadComplete) {
		return;
	}

	if (typeof panel.populateActionsPanel === "function") {
		panel.populateActionsPanel();
	}
	if (typeof panel.populateOngoingProjects === "function") {
		panel.populateOngoingProjects();
	}
}

if (!DiplomacyManager.__sabotageForeignRelationsAvailabilityWrapped) {
	const queryAvailableProjectData = DiplomacyManager.queryAvailableProjectData;

	DiplomacyManager.queryAvailableProjectData = function (targetPlayerID) {
		const result = queryAvailableProjectData.call(this, targetPlayerID);
		const selectedTargetID =
			targetPlayerID != null && targetPlayerID !== PlayerIds.NO_PLAYER
				? targetPlayerID
				: this.selectedPlayerID;

		this._availableEsionage = aggregateSabotageForeignRelationsProjects(
			this._availableEsionage,
			selectedTargetID
		);
		return result;
	};

	DiplomacyManager.__sabotageForeignRelationsAvailabilityWrapped = true;
}

if (!DiplomacyManager.__sabotageForeignRelationsTargetPickerWrapped) {
	const clickStartProject = DiplomacyManager.clickStartProject;

	DiplomacyManager.clickStartProject = function (projectData) {
		if (!projectData?.__sabotageForeignRelationsOptions?.length) {
			return clickStartProject.call(this, projectData);
		}

		this._selectedProjectData = projectData;
		return ContextManager.push("screen-sabotage-foreign-relations-target-select", {
			createMouseGuard: true,
			singleton: true,
		});
	};

	DiplomacyManager.__sabotageForeignRelationsTargetPickerWrapped = true;
}

if (!DiplomacyManager.__sabotageForeignRelationsRefreshListenersRegistered) {
	window.addEventListener(AVAILABILITY_CHANGED_EVENT, refreshVisibleActionsPanel);
	engine.on("DiplomacyRelationshipChanged", refreshSelectedLeaderForThirdPartyChange);
	engine.on("DiplomacyRelationshipLevelChanged", refreshSelectedLeaderForThirdPartyChange);
	engine.on("DiplomacyRelationshipStatusChanged", refreshSelectedLeaderForThirdPartyChange);
	engine.on("DiplomacyDeclareWar", refreshSelectedLeaderForThirdPartyChange);
	engine.on("DiplomacyMakePeace", refreshSelectedLeaderForThirdPartyChange);
	engine.on("DiplomacyQueueChanged", refreshSelectedLeaderForThirdPartyChange);
	engine.on("DiplomacyEventEnded", refreshSelectedLeaderForThirdPartyChange);
	engine.on("DiplomacyEventCanceled", refreshSelectedLeaderForThirdPartyChange);
	engine.on("DiplomacyTreasuryChanged", refreshForLocalInfluenceChange);
	DiplomacyManager.__sabotageForeignRelationsRefreshListenersRegistered = true;
}
