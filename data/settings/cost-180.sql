UPDATE DiplomaticActionInfluenceCosts
SET InfCostNoRelationship = 180,
    InfCostHostile = 180,
    InfCostUnfriendly = 180,
    InfCostNeutral = 180,
    InfCostFriendly = 180,
    InfCostHelpful = 180
WHERE DiplomacyActionType LIKE 'DIPLOMACY_ACTION_SOW_DISCORD_%';
