-- Civilization VII's native espionage behaviors only retain targets for
-- Firaxis-owned action IDs. Sow Discord therefore encodes both leaders in the
-- action type: target A is the selected leader, and partner B is A's ally whose
-- relationship with A will be damaged when the operation completes.

INSERT OR IGNORE INTO Types (Type, Kind)
SELECT
    'DIPLOMACY_ACTION_SOW_DISCORD_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType,
    'KIND_DIPLOMACY_ACTION'
FROM Leaders AS targets
CROSS JOIN Leaders AS partners
WHERE targets.IsMajorLeader = 1
  AND targets.IsBarbarianLeader = 0
  AND targets.IsIndependentLeader = 0
  AND partners.IsMajorLeader = 1
  AND partners.IsBarbarianLeader = 0
  AND partners.IsIndependentLeader = 0
  AND targets.LeaderType <> partners.LeaderType;

INSERT OR IGNORE INTO Types (Type, Kind)
SELECT
    'DIPLOMACY_SOW_DISCORD_STARTED_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType,
    'KIND_DIPLOMACY_ACTION_STAGE'
FROM Leaders AS targets
CROSS JOIN Leaders AS partners
WHERE targets.IsMajorLeader = 1
  AND targets.IsBarbarianLeader = 0
  AND targets.IsIndependentLeader = 0
  AND partners.IsMajorLeader = 1
  AND partners.IsBarbarianLeader = 0
  AND partners.IsIndependentLeader = 0
  AND targets.LeaderType <> partners.LeaderType;

INSERT OR IGNORE INTO Types (Type, Kind)
SELECT
    'DIPLOMACY_SOW_DISCORD_COMPLETE_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType,
    'KIND_DIPLOMACY_ACTION_STAGE'
FROM Leaders AS targets
CROSS JOIN Leaders AS partners
WHERE targets.IsMajorLeader = 1
  AND targets.IsBarbarianLeader = 0
  AND targets.IsIndependentLeader = 0
  AND partners.IsMajorLeader = 1
  AND partners.IsBarbarianLeader = 0
  AND partners.IsIndependentLeader = 0
  AND targets.LeaderType <> partners.LeaderType;

INSERT OR IGNORE INTO DiplomacyActions
    (DiplomacyActionType, Name, Description, BaseTokenCost, BaseDuration,
     RandomInitialProgress, Symmetrical, RevealChance, SuccessChance, UIIconPath)
SELECT
    'DIPLOMACY_ACTION_SOW_DISCORD_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType,
    'LOC_DIPLOMACY_SOW_DISCORD_NAME',
    'LOC_DIPLOMACY_SOW_DISCORD_DESCRIPTION',
    1, 10, 0, 1, 0, 100, 'blp:esp_stealtech_negative'
FROM Leaders AS targets
CROSS JOIN Leaders AS partners
WHERE targets.IsMajorLeader = 1
  AND targets.IsBarbarianLeader = 0
  AND targets.IsIndependentLeader = 0
  AND partners.IsMajorLeader = 1
  AND partners.IsBarbarianLeader = 0
  AND partners.IsIndependentLeader = 0
  AND targets.LeaderType <> partners.LeaderType;

INSERT OR IGNORE INTO DiplomaticActionValidTokens (DiplomacyActionType, TokenType)
SELECT
    'DIPLOMACY_ACTION_SOW_DISCORD_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType,
    'DIPLOMACY_TOKEN_GLOBAL'
FROM Leaders AS targets
CROSS JOIN Leaders AS partners
WHERE targets.IsMajorLeader = 1
  AND targets.IsBarbarianLeader = 0
  AND targets.IsIndependentLeader = 0
  AND partners.IsMajorLeader = 1
  AND partners.IsBarbarianLeader = 0
  AND partners.IsIndependentLeader = 0
  AND targets.LeaderType <> partners.LeaderType;

INSERT OR IGNORE INTO DiplomaticActionStages
    (StageType, DiplomacyActionType, ProgressRequirement, CheckForTurnedBasedInfluenceCost)
SELECT
    'DIPLOMACY_SOW_DISCORD_STARTED_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType,
    'DIPLOMACY_ACTION_SOW_DISCORD_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType,
    0, 1
FROM Leaders AS targets
CROSS JOIN Leaders AS partners
WHERE targets.IsMajorLeader = 1
  AND targets.IsBarbarianLeader = 0
  AND targets.IsIndependentLeader = 0
  AND partners.IsMajorLeader = 1
  AND partners.IsBarbarianLeader = 0
  AND partners.IsIndependentLeader = 0
  AND targets.LeaderType <> partners.LeaderType;

INSERT OR IGNORE INTO DiplomaticActionStages
    (StageType, DiplomacyActionType, ProgressRequirement)
SELECT
    'DIPLOMACY_SOW_DISCORD_COMPLETE_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType,
    'DIPLOMACY_ACTION_SOW_DISCORD_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType,
    10
FROM Leaders AS targets
CROSS JOIN Leaders AS partners
WHERE targets.IsMajorLeader = 1
  AND targets.IsBarbarianLeader = 0
  AND targets.IsIndependentLeader = 0
  AND partners.IsMajorLeader = 1
  AND partners.IsBarbarianLeader = 0
  AND partners.IsIndependentLeader = 0
  AND targets.LeaderType <> partners.LeaderType;

-- Each target leader gets a reusable subject requirement. The UI fails closed
-- when a game contains duplicate living instances of either encoded leader.
INSERT OR IGNORE INTO RequirementSets (RequirementSetId, RequirementSetType)
SELECT 'SOW_DISCORD_TARGET_IS_' || LeaderType, 'REQUIREMENTSET_TEST_ALL'
FROM Leaders
WHERE IsMajorLeader = 1
  AND IsBarbarianLeader = 0
  AND IsIndependentLeader = 0;

INSERT OR IGNORE INTO Requirements (RequirementId, RequirementType)
SELECT 'SOW_DISCORD_REQUIRE_TARGET_' || LeaderType, 'REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES'
FROM Leaders
WHERE IsMajorLeader = 1
  AND IsBarbarianLeader = 0
  AND IsIndependentLeader = 0;

INSERT OR IGNORE INTO RequirementSetRequirements (RequirementSetId, RequirementId)
SELECT
    'SOW_DISCORD_TARGET_IS_' || LeaderType,
    'SOW_DISCORD_REQUIRE_TARGET_' || LeaderType
FROM Leaders
WHERE IsMajorLeader = 1
  AND IsBarbarianLeader = 0
  AND IsIndependentLeader = 0;

INSERT OR IGNORE INTO RequirementArguments (RequirementId, Name, Value)
SELECT
    'SOW_DISCORD_REQUIRE_TARGET_' || LeaderType,
    'LeaderType',
    LeaderType
FROM Leaders
WHERE IsMajorLeader = 1
  AND IsBarbarianLeader = 0
  AND IsIndependentLeader = 0;

-- Clone the GameEffects templates selected by the relationship-damage setting.
-- The completion modifier finds target A among all major players, then attaches
-- the relationship modifier directly to A. This avoids the missing DAE target.
INSERT OR IGNORE INTO Modifiers
    (ModifierId, ModifierType, NewOnly, OwnerRequirementSetId, OwnerStackLimit,
     Permanent, RunOnce, SubjectRequirementSetId, SubjectStackLimit)
SELECT
    'SOW_DISCORD_COMPLETE_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType,
    template.ModifierType,
    template.NewOnly,
    template.OwnerRequirementSetId,
    template.OwnerStackLimit,
    template.Permanent,
    template.RunOnce,
    'SOW_DISCORD_TARGET_IS_' || targets.LeaderType,
    template.SubjectStackLimit
FROM Leaders AS targets
CROSS JOIN Leaders AS partners
CROSS JOIN Modifiers AS template
WHERE targets.IsMajorLeader = 1
  AND targets.IsBarbarianLeader = 0
  AND targets.IsIndependentLeader = 0
  AND partners.IsMajorLeader = 1
  AND partners.IsBarbarianLeader = 0
  AND partners.IsIndependentLeader = 0
  AND targets.LeaderType <> partners.LeaderType
  AND template.ModifierId = 'SOW_DISCORD_TEMPLATE_COMPLETE';

INSERT OR IGNORE INTO Modifiers
    (ModifierId, ModifierType, NewOnly, OwnerRequirementSetId, OwnerStackLimit,
     Permanent, RunOnce, SubjectRequirementSetId, SubjectStackLimit)
SELECT
    'SOW_DISCORD_RELATIONSHIP_HIT_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType,
    template.ModifierType,
    template.NewOnly,
    template.OwnerRequirementSetId,
    template.OwnerStackLimit,
    template.Permanent,
    template.RunOnce,
    template.SubjectRequirementSetId,
    template.SubjectStackLimit
FROM Leaders AS targets
CROSS JOIN Leaders AS partners
CROSS JOIN Modifiers AS template
WHERE targets.IsMajorLeader = 1
  AND targets.IsBarbarianLeader = 0
  AND targets.IsIndependentLeader = 0
  AND partners.IsMajorLeader = 1
  AND partners.IsBarbarianLeader = 0
  AND partners.IsIndependentLeader = 0
  AND targets.LeaderType <> partners.LeaderType
  AND template.ModifierId = 'SOW_DISCORD_TEMPLATE_RELATIONSHIP_HIT';

INSERT OR IGNORE INTO ModifierArguments (ModifierId, Name, Value)
SELECT
    'SOW_DISCORD_COMPLETE_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType,
    'ModifierId',
    'SOW_DISCORD_RELATIONSHIP_HIT_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType
FROM Leaders AS targets
CROSS JOIN Leaders AS partners
WHERE targets.IsMajorLeader = 1
  AND targets.IsBarbarianLeader = 0
  AND targets.IsIndependentLeader = 0
  AND partners.IsMajorLeader = 1
  AND partners.IsBarbarianLeader = 0
  AND partners.IsIndependentLeader = 0
  AND targets.LeaderType <> partners.LeaderType;

INSERT OR IGNORE INTO ModifierArguments (ModifierId, Name, Value)
SELECT
    'SOW_DISCORD_RELATIONSHIP_HIT_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType,
    'Amount',
    amount.Value
FROM Leaders AS targets
CROSS JOIN Leaders AS partners
CROSS JOIN ModifierArguments AS amount
WHERE targets.IsMajorLeader = 1
  AND targets.IsBarbarianLeader = 0
  AND targets.IsIndependentLeader = 0
  AND partners.IsMajorLeader = 1
  AND partners.IsBarbarianLeader = 0
  AND partners.IsIndependentLeader = 0
  AND targets.LeaderType <> partners.LeaderType
  AND amount.ModifierId = 'SOW_DISCORD_TEMPLATE_RELATIONSHIP_HIT'
  AND amount.Name = 'Amount';

INSERT OR IGNORE INTO ModifierArguments (ModifierId, Name, Value)
SELECT
    'SOW_DISCORD_RELATIONSHIP_HIT_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType,
    'TargetLeader',
    partners.LeaderType
FROM Leaders AS targets
CROSS JOIN Leaders AS partners
WHERE targets.IsMajorLeader = 1
  AND targets.IsBarbarianLeader = 0
  AND targets.IsIndependentLeader = 0
  AND partners.IsMajorLeader = 1
  AND partners.IsBarbarianLeader = 0
  AND partners.IsIndependentLeader = 0
  AND targets.LeaderType <> partners.LeaderType;

-- OneShot=0 is required for Civilization VII 1.4.1 to evaluate a completion-
-- stage GameEffect. The attached relationship modifier is run-once and permanent.
INSERT OR IGNORE INTO EnterStageModifiers (StageType, ModifierId, OneShot)
SELECT
    'DIPLOMACY_SOW_DISCORD_COMPLETE_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType,
    'SOW_DISCORD_COMPLETE_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType,
    0
FROM Leaders AS targets
CROSS JOIN Leaders AS partners
WHERE targets.IsMajorLeader = 1
  AND targets.IsBarbarianLeader = 0
  AND targets.IsIndependentLeader = 0
  AND partners.IsMajorLeader = 1
  AND partners.IsBarbarianLeader = 0
  AND partners.IsIndependentLeader = 0
  AND targets.LeaderType <> partners.LeaderType;

INSERT OR IGNORE INTO DiplomaticProjects_UI_Data
    (DiplomacyActionType, DiplomacyActionGroup, PlayerOperationType, UIStartProject,
     Target1Type, Target2Type, MaxNumEnvoys, MinNumVirtEnvoys, MaxNumVirtEnvoys,
     MaxNumSupportEnvoys, MaxNumOpposeEnvoys, Description, ActiveDescription,
     DescriptionDetailsInitialPlayer, DescriptionDetailsTargetPlayer)
SELECT
    'DIPLOMACY_ACTION_SOW_DISCORD_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType,
    'DIPLOMACY_ACTION_GROUP_ESPIONAGE',
    'COOPERATIVE_YIELDS_DIPLOMATIC_ACTION',
    1,
    'DIPLOMACY_TARGET_PLAYER',
    'DIPLOMACY_TARGET_NONE',
    1, 1, 1, 0, 0,
    'LOC_DIPLOMACY_SOW_DISCORD_INITIAL',
    'LOC_DIPLOMACY_SOW_DISCORD_ACTIVE',
    'LOC_DIPLOMACY_SOW_DISCORD_DETAILS',
    'LOC_DIPLOMACY_SOW_DISCORD_TARGET_DETAILS'
FROM Leaders AS targets
CROSS JOIN Leaders AS partners
WHERE targets.IsMajorLeader = 1
  AND targets.IsBarbarianLeader = 0
  AND targets.IsIndependentLeader = 0
  AND partners.IsMajorLeader = 1
  AND partners.IsBarbarianLeader = 0
  AND partners.IsIndependentLeader = 0
  AND targets.LeaderType <> partners.LeaderType;

INSERT OR IGNORE INTO DiplomaticActionInfluenceCosts
    (DiplomacyActionType, InfCostNoRelationship, InfCostHostile, InfCostUnfriendly,
     InfCostNeutral, InfCostFriendly, InfCostHelpful, InfCostPerTurn)
SELECT
    'DIPLOMACY_ACTION_SOW_DISCORD_TARGET_' || targets.LeaderType || '_PARTNER_' || partners.LeaderType,
    120, 120, 120, 120, 120, 120, 0
FROM Leaders AS targets
CROSS JOIN Leaders AS partners
WHERE targets.IsMajorLeader = 1
  AND targets.IsBarbarianLeader = 0
  AND targets.IsIndependentLeader = 0
  AND partners.IsMajorLeader = 1
  AND partners.IsBarbarianLeader = 0
  AND partners.IsIndependentLeader = 0
  AND targets.LeaderType <> partners.LeaderType;
