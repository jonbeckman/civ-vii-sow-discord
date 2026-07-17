UPDATE DiplomacyActions
SET BaseDuration = 15
WHERE DiplomacyActionType LIKE 'DIPLOMACY_ACTION_SOW_DISCORD_%';

UPDATE DiplomaticActionStages
SET ProgressRequirement = 15
WHERE StageType LIKE 'DIPLOMACY_SOW_DISCORD_COMPLETE_%';
