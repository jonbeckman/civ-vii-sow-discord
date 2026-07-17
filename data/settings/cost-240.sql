UPDATE DiplomaticActionInfluenceCosts
SET InfCostNoRelationship = 240,
    InfCostHostile = 240,
    InfCostUnfriendly = 240,
    InfCostNeutral = 240,
    InfCostFriendly = 240,
    InfCostHelpful = 240
WHERE DiplomacyActionType LIKE 'DIPLOMACY_ACTION_SOW_DISCORD_%';
