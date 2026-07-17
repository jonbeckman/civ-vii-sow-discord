import DiplomacyManager from "/base-standard/ui/diplomacy/diplomacy-manager.js";

const ACTION_PREFIX = "DIPLOMACY_ACTION_SOW_DISCORD_TARGET_";
const PARTNER_MARKER = "_PARTNER_";
const COST_MARKER = "_COST_";
const COST_TIERS = Object.freeze({
	HOSTILE: 60,
	UNFRIENDLY: 90,
	NEUTRAL: 120,
	FRIENDLY: 180,
	HELPFUL: 240,
	ALLIED: 360,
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

function eligibleProject(project, selectedTargetID, activePairs) {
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

	const matchingTargets = [];
	const matchingPartners = [];
	for (const playerID of Players.getAliveMajorIds()) {
		const configuration = Configuration.getPlayer(playerID);
		if (configuration?.leaderTypeName === encoded.targetLeaderType) {
			matchingTargets.push(playerID);
		}

		if (configuration?.leaderTypeName === encoded.partnerLeaderType) {
			const partner = Players.get(playerID);
			if (partner) {
				matchingPartners.push(partner);
			}
		}
	}

	if (
		matchingTargets.length !== 1 ||
		matchingTargets[0] !== selectedTargetID ||
		matchingPartners.length !== 1
	) {
		return null;
	}

	const partner = matchingPartners[0];
	if (
		partner.id === localPlayerID ||
		partner.id === selectedTargetID ||
		!localPlayer.Diplomacy.hasMet(selectedTargetID) ||
		!localPlayer.Diplomacy.hasMet(partner.id) ||
		!selectedTarget.Diplomacy.hasMet(partner.id) ||
		relationshipCostTier(selectedTarget, partner) !== encoded.costTier
	) {
		return null;
	}

	return partner;
}

function decorateProject(project, partner) {
	const leaderName = partnerDisplayName(partner);
	project.actionDisplayName = Locale.compose("LOC_DIPLOMACY_SOW_DISCORD_NAME_WITH_LEADER", leaderName);
	project.projectDescription = Locale.compose(
		"LOC_DIPLOMACY_SOW_DISCORD_DESCRIPTION_WITH_LEADER",
		leaderName
	);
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
	];
	if (changedPlayers.includes(selectedPlayerID)) {
		window.dispatchEvent(new CustomEvent("diplomacy-selected-player-changed"));
	}
}

if (!DiplomacyManager.__sowDiscordAvailabilityWrapped) {
	const queryAvailableProjectData = DiplomacyManager.queryAvailableProjectData;

	DiplomacyManager.queryAvailableProjectData = function (targetPlayerID) {
		const result = queryAvailableProjectData.call(this, targetPlayerID);
		const selectedTargetID =
			targetPlayerID != null && targetPlayerID !== PlayerIds.NO_PLAYER
				? targetPlayerID
				: this.selectedPlayerID;
		const activePairs = activePairKeys(GameContext.localPlayerID);

		this._availableEsionage = this._availableEsionage.filter((project) => {
			if (!project.actionTypeName?.startsWith(ACTION_PREFIX)) {
				return true;
			}

			const partner = eligibleProject(project, selectedTargetID, activePairs);
			if (!partner) {
				return false;
			}

			decorateProject(project, partner);
			return true;
		});

		return result;
	};

	DiplomacyManager.__sowDiscordAvailabilityWrapped = true;
}

if (!DiplomacyManager.__sowDiscordRefreshListenersRegistered) {
	engine.on("DiplomacyRelationshipChanged", refreshSelectedLeaderForThirdPartyChange);
	engine.on("DiplomacyRelationshipLevelChanged", refreshSelectedLeaderForThirdPartyChange);
	engine.on("DiplomacyRelationshipStatusChanged", refreshSelectedLeaderForThirdPartyChange);
	engine.on("DiplomacyDeclareWar", refreshSelectedLeaderForThirdPartyChange);
	engine.on("DiplomacyMakePeace", refreshSelectedLeaderForThirdPartyChange);
	DiplomacyManager.__sowDiscordRefreshListenersRegistered = true;
}
