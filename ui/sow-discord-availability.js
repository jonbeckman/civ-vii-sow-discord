import DiplomacyManager from "/base-standard/ui/diplomacy/diplomacy-manager.js";

const ACTION_PREFIX = "DIPLOMACY_ACTION_SOW_DISCORD_TARGET_";
const PARTNER_MARKER = "_PARTNER_";

function encodedLeaderTypes(project) {
	if (!project.actionTypeName?.startsWith(ACTION_PREFIX)) {
		return null;
	}

	const encodedPair = project.actionTypeName.slice(ACTION_PREFIX.length);
	const markerIndex = encodedPair.indexOf(PARTNER_MARKER);
	if (markerIndex < 1) {
		return null;
	}

	return {
		targetLeaderType: encodedPair.slice(0, markerIndex),
		partnerLeaderType: encodedPair.slice(markerIndex + PARTNER_MARKER.length),
	};
}

function partnerDisplayName(partner) {
	const leader = partner ? GameInfo.Leaders.lookup(partner.leaderType) : null;
	return leader ? Locale.compose(leader.Name) : Locale.compose("LOC_DIPLOMACY_UNKNOWN_LEADER");
}

function eligiblePartner(project, selectedTargetID) {
	const encodedLeaders = encodedLeaderTypes(project);
	const localPlayerID = GameContext.localPlayerID;
	const localPlayer = Players.get(localPlayerID);
	const selectedTarget = Players.get(selectedTargetID);

	if (
		!encodedLeaders ||
		!localPlayer?.Diplomacy ||
		!selectedTarget?.isMajor ||
		selectedTargetID === localPlayerID
	) {
		return null;
	}

	const matchingTargets = [];
	const matchingPartners = [];
	for (const playerID of Players.getAliveMajorIds()) {
		const configuration = Configuration.getPlayer(playerID);
		if (configuration?.leaderTypeName === encodedLeaders.targetLeaderType) {
			matchingTargets.push(playerID);
		}

		if (
			playerID !== localPlayerID &&
			playerID !== selectedTargetID &&
			configuration?.leaderTypeName === encodedLeaders.partnerLeaderType
		) {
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
	return localPlayer.Diplomacy.hasMet(partner.id) && selectedTarget.Diplomacy?.hasAllied(partner.id)
		? partner
		: null;
}

function decorateProject(project, partner) {
	const leaderName = partnerDisplayName(partner);
	project.actionDisplayName = Locale.compose("LOC_DIPLOMACY_SOW_DISCORD_NAME_WITH_LEADER", leaderName);
	project.projectDescription = Locale.compose(
		"LOC_DIPLOMACY_SOW_DISCORD_DESCRIPTION_WITH_LEADER",
		leaderName
	);
}

if (!DiplomacyManager.__sowDiscordAvailabilityWrapped) {
	const queryAvailableProjectData = DiplomacyManager.queryAvailableProjectData;

	DiplomacyManager.queryAvailableProjectData = function (targetPlayerID) {
		const result = queryAvailableProjectData.call(this, targetPlayerID);
		const selectedTargetID =
			targetPlayerID != null && targetPlayerID !== PlayerIds.NO_PLAYER
				? targetPlayerID
				: this.selectedPlayerID;

		this._availableEsionage = this._availableEsionage.filter((project) => {
			if (!project.actionTypeName?.startsWith(ACTION_PREFIX)) {
				return true;
			}

			const partner = eligiblePartner(project, selectedTargetID);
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
