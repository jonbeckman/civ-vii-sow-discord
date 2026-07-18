-- Civilization VII's native espionage behaviors only retain targets for
-- Firaxis-owned action IDs. Sow Discord therefore encodes both foreign leaders
-- in the action type: target A is the selected leader, and partner B is the
-- leader whose relationship with A will be damaged when the operation ends.
--
-- Native Influence pricing is based on the initiator's relationship with the
-- selected leader. To keep the player's relationships out of the calculation,
-- each ordered pair has one fixed-price action variant per A-to-B relationship
-- tier. The UI exposes only the variant matching A's current relationship to B.

CREATE TABLE IF NOT EXISTS SowDiscordLeaderPairs (
    TargetLeaderType TEXT NOT NULL,
    PartnerLeaderType TEXT NOT NULL,
    PRIMARY KEY (TargetLeaderType, PartnerLeaderType)
);

DELETE FROM SowDiscordLeaderPairs;

INSERT INTO SowDiscordLeaderPairs (TargetLeaderType, PartnerLeaderType)
SELECT targets.LeaderType, partners.LeaderType
FROM Leaders AS targets
CROSS JOIN Leaders AS partners
WHERE targets.IsMajorLeader = 1
  AND targets.IsBarbarianLeader = 0
  AND targets.IsIndependentLeader = 0
  AND partners.IsMajorLeader = 1
  AND partners.IsBarbarianLeader = 0
  AND partners.IsIndependentLeader = 0
  AND targets.LeaderType <> partners.LeaderType;

CREATE TABLE IF NOT EXISTS SowDiscordCostTiers (
    CostTier TEXT NOT NULL PRIMARY KEY,
    InfluenceCost INTEGER NOT NULL,
    SortIndex INTEGER NOT NULL
);

DELETE FROM SowDiscordCostTiers;

INSERT INTO SowDiscordCostTiers (CostTier, InfluenceCost, SortIndex)
VALUES
    ('HOSTILE', 90, 10),
    ('UNFRIENDLY', 120, 20),
    ('NEUTRAL', 150, 30),
    ('FRIENDLY', 210, 40),
    ('HELPFUL', 280, 50),
    ('ALLIED', 390, 60);

INSERT OR IGNORE INTO Types (Type, Kind)
SELECT
    'DIPLOMACY_ACTION_SOW_DISCORD_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType || '_COST_' || costs.CostTier,
    'KIND_DIPLOMACY_ACTION'
FROM SowDiscordLeaderPairs AS pairs
CROSS JOIN SowDiscordCostTiers AS costs;

INSERT OR IGNORE INTO Types (Type, Kind)
SELECT
    'DIPLOMACY_SOW_DISCORD_STARTED_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType || '_COST_' || costs.CostTier,
    'KIND_DIPLOMACY_ACTION_STAGE'
FROM SowDiscordLeaderPairs AS pairs
CROSS JOIN SowDiscordCostTiers AS costs;

INSERT OR IGNORE INTO Types (Type, Kind)
SELECT
    'DIPLOMACY_SOW_DISCORD_COMPLETE_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType || '_COST_' || costs.CostTier,
    'KIND_DIPLOMACY_ACTION_STAGE'
FROM SowDiscordLeaderPairs AS pairs
CROSS JOIN SowDiscordCostTiers AS costs;

INSERT OR IGNORE INTO DiplomacyActions
    (DiplomacyActionType, Name, Description, BaseTokenCost, BaseDuration,
     RandomInitialProgress, Symmetrical, RevealChance, SuccessChance, UIIconPath)
SELECT
    'DIPLOMACY_ACTION_SOW_DISCORD_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType || '_COST_' || costs.CostTier,
    'LOC_DIPLOMACY_SOW_DISCORD_NAME',
    'LOC_DIPLOMACY_SOW_DISCORD_DESCRIPTION',
    1, 10, 0, 1, 0, 100, 'blp:esp_stealtech_negative'
FROM SowDiscordLeaderPairs AS pairs
CROSS JOIN SowDiscordCostTiers AS costs;

INSERT OR IGNORE INTO DiplomaticActionValidTokens (DiplomacyActionType, TokenType)
SELECT
    'DIPLOMACY_ACTION_SOW_DISCORD_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType || '_COST_' || costs.CostTier,
    'DIPLOMACY_TOKEN_GLOBAL'
FROM SowDiscordLeaderPairs AS pairs
CROSS JOIN SowDiscordCostTiers AS costs;

INSERT OR IGNORE INTO DiplomaticActionStages
    (StageType, DiplomacyActionType, ProgressRequirement, CheckForTurnedBasedInfluenceCost)
SELECT
    'DIPLOMACY_SOW_DISCORD_STARTED_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType || '_COST_' || costs.CostTier,
    'DIPLOMACY_ACTION_SOW_DISCORD_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType || '_COST_' || costs.CostTier,
    0, 1
FROM SowDiscordLeaderPairs AS pairs
CROSS JOIN SowDiscordCostTiers AS costs;

INSERT OR IGNORE INTO DiplomaticActionStages
    (StageType, DiplomacyActionType, ProgressRequirement)
SELECT
    'DIPLOMACY_SOW_DISCORD_COMPLETE_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType || '_COST_' || costs.CostTier,
    'DIPLOMACY_ACTION_SOW_DISCORD_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType || '_COST_' || costs.CostTier,
    10
FROM SowDiscordLeaderPairs AS pairs
CROSS JOIN SowDiscordCostTiers AS costs;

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

-- Clone the selected GameEffects templates once per ordered leader pair. The
-- completion modifier finds target A among all major players, then attaches the
-- relationship modifier directly to A. Pricing variants share these modifiers.
--
-- A saved game that predates Sow Discord has no relationship-hit setup value,
-- so none of the relationship-* criteria will load a configured template.
-- Prefer the configured template when present and otherwise use the always-
-- loaded 60-point default. This keeps the action functional in an existing
-- save without changing the behavior of games created with the setting.
INSERT OR IGNORE INTO Modifiers
    (ModifierId, ModifierType, NewOnly, OwnerRequirementSetId, OwnerStackLimit,
     Permanent, RunOnce, SubjectRequirementSetId, SubjectStackLimit)
SELECT
    'SOW_DISCORD_COMPLETE_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType,
    template.ModifierType,
    template.NewOnly,
    template.OwnerRequirementSetId,
    template.OwnerStackLimit,
    template.Permanent,
    template.RunOnce,
    'SOW_DISCORD_TARGET_IS_' || pairs.TargetLeaderType,
    template.SubjectStackLimit
FROM SowDiscordLeaderPairs AS pairs
CROSS JOIN Modifiers AS template
WHERE template.ModifierId IN (
    'SOW_DISCORD_TEMPLATE_COMPLETE',
    'SOW_DISCORD_DEFAULT_TEMPLATE_COMPLETE'
)
  AND (
      template.ModifierId = 'SOW_DISCORD_TEMPLATE_COMPLETE'
      OR NOT EXISTS (
          SELECT 1
          FROM Modifiers AS configured
          WHERE configured.ModifierId = 'SOW_DISCORD_TEMPLATE_COMPLETE'
      )
  );

INSERT OR IGNORE INTO Modifiers
    (ModifierId, ModifierType, NewOnly, OwnerRequirementSetId, OwnerStackLimit,
     Permanent, RunOnce, SubjectRequirementSetId, SubjectStackLimit)
SELECT
    'SOW_DISCORD_RELATIONSHIP_HIT_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType,
    template.ModifierType,
    template.NewOnly,
    template.OwnerRequirementSetId,
    template.OwnerStackLimit,
    template.Permanent,
    template.RunOnce,
    template.SubjectRequirementSetId,
    template.SubjectStackLimit
FROM SowDiscordLeaderPairs AS pairs
CROSS JOIN Modifiers AS template
WHERE template.ModifierId IN (
    'SOW_DISCORD_TEMPLATE_RELATIONSHIP_HIT',
    'SOW_DISCORD_DEFAULT_TEMPLATE_RELATIONSHIP_HIT'
)
  AND (
      template.ModifierId = 'SOW_DISCORD_TEMPLATE_RELATIONSHIP_HIT'
      OR NOT EXISTS (
          SELECT 1
          FROM Modifiers AS configured
          WHERE configured.ModifierId = 'SOW_DISCORD_TEMPLATE_RELATIONSHIP_HIT'
      )
  );

INSERT OR IGNORE INTO ModifierArguments (ModifierId, Name, Value)
SELECT
    'SOW_DISCORD_COMPLETE_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType,
    'ModifierId',
    'SOW_DISCORD_RELATIONSHIP_HIT_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType
FROM SowDiscordLeaderPairs AS pairs;

INSERT OR IGNORE INTO ModifierArguments (ModifierId, Name, Value)
SELECT
    'SOW_DISCORD_RELATIONSHIP_HIT_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType,
    'Amount',
    amount.Value
FROM SowDiscordLeaderPairs AS pairs
CROSS JOIN ModifierArguments AS amount
WHERE amount.ModifierId IN (
    'SOW_DISCORD_TEMPLATE_RELATIONSHIP_HIT',
    'SOW_DISCORD_DEFAULT_TEMPLATE_RELATIONSHIP_HIT'
)
  AND amount.Name = 'Amount'
  AND (
      amount.ModifierId = 'SOW_DISCORD_TEMPLATE_RELATIONSHIP_HIT'
      OR NOT EXISTS (
          SELECT 1
          FROM ModifierArguments AS configured
          WHERE configured.ModifierId = 'SOW_DISCORD_TEMPLATE_RELATIONSHIP_HIT'
            AND configured.Name = 'Amount'
      )
  );

INSERT OR IGNORE INTO ModifierArguments (ModifierId, Name, Value)
SELECT
    'SOW_DISCORD_RELATIONSHIP_HIT_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType,
    'TargetLeader',
    pairs.PartnerLeaderType
FROM SowDiscordLeaderPairs AS pairs;

-- OneShot=0 is required for Civilization VII 1.4.1 to evaluate a completion-
-- stage GameEffect. The attached relationship modifier is run-once and permanent.
INSERT OR IGNORE INTO EnterStageModifiers (StageType, ModifierId, OneShot)
SELECT
    'DIPLOMACY_SOW_DISCORD_COMPLETE_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType || '_COST_' || costs.CostTier,
    'SOW_DISCORD_COMPLETE_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType,
    0
FROM SowDiscordLeaderPairs AS pairs
CROSS JOIN SowDiscordCostTiers AS costs;

INSERT OR IGNORE INTO DiplomaticProjects_UI_Data
    (DiplomacyActionType, DiplomacyActionGroup, PlayerOperationType, UIStartProject,
     Target1Type, Target2Type, MaxNumEnvoys, MinNumVirtEnvoys, MaxNumVirtEnvoys,
     MaxNumSupportEnvoys, MaxNumOpposeEnvoys, Description, ActiveDescription,
     DescriptionDetailsInitialPlayer, DescriptionDetailsTargetPlayer)
SELECT
    'DIPLOMACY_ACTION_SOW_DISCORD_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType || '_COST_' || costs.CostTier,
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
FROM SowDiscordLeaderPairs AS pairs
CROSS JOIN SowDiscordCostTiers AS costs;

-- Every native relationship column is deliberately identical for a given
-- variant. This prevents the initiator's relationships from changing the cost.
INSERT OR IGNORE INTO DiplomaticActionInfluenceCosts
    (DiplomacyActionType, InfCostNoRelationship, InfCostHostile, InfCostUnfriendly,
     InfCostNeutral, InfCostFriendly, InfCostHelpful, InfCostPerTurn)
SELECT
    'DIPLOMACY_ACTION_SOW_DISCORD_TARGET_' || pairs.TargetLeaderType ||
        '_PARTNER_' || pairs.PartnerLeaderType || '_COST_' || costs.CostTier,
    costs.InfluenceCost,
    costs.InfluenceCost,
    costs.InfluenceCost,
    costs.InfluenceCost,
    costs.InfluenceCost,
    costs.InfluenceCost,
    0
FROM SowDiscordLeaderPairs AS pairs
CROSS JOIN SowDiscordCostTiers AS costs;
