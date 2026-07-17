UPDATE DiplomacyActions
SET BaseDuration = 10
WHERE DiplomacyActionType LIKE 'DIPLOMACY_ACTION_SOW_DISCORD_%';

UPDATE DiplomaticActionStages
SET ProgressRequirement = 10
WHERE StageType LIKE 'DIPLOMACY_SOW_DISCORD_COMPLETE_%';
