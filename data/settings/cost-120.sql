UPDATE DiplomaticActionInfluenceCosts
SET InfCostNoRelationship = 120,
    InfCostHostile = 120,
    InfCostUnfriendly = 120,
    InfCostNeutral = 120,
    InfCostFriendly = 120,
    InfCostHelpful = 120
WHERE DiplomacyActionType LIKE 'DIPLOMACY_ACTION_SOW_DISCORD_%';
