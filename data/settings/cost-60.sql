UPDATE DiplomaticActionInfluenceCosts
SET InfCostNoRelationship = 60,
    InfCostHostile = 60,
    InfCostUnfriendly = 60,
    InfCostNeutral = 60,
    InfCostFriendly = 60,
    InfCostHelpful = 60
WHERE DiplomacyActionType LIKE 'DIPLOMACY_ACTION_SOW_DISCORD_%';
