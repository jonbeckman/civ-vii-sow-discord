-- Sow Discord technical-spike setup options.

INSERT OR REPLACE INTO ParameterGroups (GroupID, Name)
VALUES
    ('SowDiscordOptions', 'LOC_SOW_DISCORD_SETTINGS_GROUP'),
    ('MPAdvancedSowDiscordOptions', 'LOC_SOW_DISCORD_SETTINGS_GROUP');

INSERT OR REPLACE INTO DomainValues
    (Domain, Value, Name, Description, SortIndex)
VALUES
    ('SowDiscordCostDomain', 'SOW_DISCORD_COST_60', 'LOC_SOW_DISCORD_COST_60', 'LOC_SOW_DISCORD_COST_VALUE_DESCRIPTION', 10),
    ('SowDiscordCostDomain', 'SOW_DISCORD_COST_120', 'LOC_SOW_DISCORD_COST_120', 'LOC_SOW_DISCORD_COST_VALUE_DESCRIPTION', 20),
    ('SowDiscordCostDomain', 'SOW_DISCORD_COST_180', 'LOC_SOW_DISCORD_COST_180', 'LOC_SOW_DISCORD_COST_VALUE_DESCRIPTION', 30),
    ('SowDiscordCostDomain', 'SOW_DISCORD_COST_240', 'LOC_SOW_DISCORD_COST_240', 'LOC_SOW_DISCORD_COST_VALUE_DESCRIPTION', 40),
    ('SowDiscordDurationDomain', 'SOW_DISCORD_DURATION_5', 'LOC_SOW_DISCORD_DURATION_5', 'LOC_SOW_DISCORD_DURATION_VALUE_DESCRIPTION', 10),
    ('SowDiscordDurationDomain', 'SOW_DISCORD_DURATION_10', 'LOC_SOW_DISCORD_DURATION_10', 'LOC_SOW_DISCORD_DURATION_VALUE_DESCRIPTION', 20),
    ('SowDiscordDurationDomain', 'SOW_DISCORD_DURATION_15', 'LOC_SOW_DISCORD_DURATION_15', 'LOC_SOW_DISCORD_DURATION_VALUE_DESCRIPTION', 30),
    ('SowDiscordDurationDomain', 'SOW_DISCORD_DURATION_20', 'LOC_SOW_DISCORD_DURATION_20', 'LOC_SOW_DISCORD_DURATION_VALUE_DESCRIPTION', 40),
    ('SowDiscordRelationshipDomain', 'SOW_DISCORD_RELATIONSHIP_30', 'LOC_SOW_DISCORD_RELATIONSHIP_30', 'LOC_SOW_DISCORD_RELATIONSHIP_VALUE_DESCRIPTION', 10),
    ('SowDiscordRelationshipDomain', 'SOW_DISCORD_RELATIONSHIP_40', 'LOC_SOW_DISCORD_RELATIONSHIP_40', 'LOC_SOW_DISCORD_RELATIONSHIP_VALUE_DESCRIPTION', 20),
    ('SowDiscordRelationshipDomain', 'SOW_DISCORD_RELATIONSHIP_50', 'LOC_SOW_DISCORD_RELATIONSHIP_50', 'LOC_SOW_DISCORD_RELATIONSHIP_VALUE_DESCRIPTION', 30),
    ('SowDiscordRelationshipDomain', 'SOW_DISCORD_RELATIONSHIP_60', 'LOC_SOW_DISCORD_RELATIONSHIP_60', 'LOC_SOW_DISCORD_RELATIONSHIP_VALUE_DESCRIPTION', 40);

INSERT OR REPLACE INTO Parameters
    (ParameterID, Name, Description, Domain, DefaultValue, Hash,
     ConfigurationGroup, ConfigurationKey,
     GroupID, GroupIDMultiplayerOverride,
     UxHint, ChangeableAfterGameStart, SortIndex)
VALUES
    ('SowDiscordCost', 'LOC_SOW_DISCORD_COST_NAME', 'LOC_SOW_DISCORD_COST_DESCRIPTION',
     'SowDiscordCostDomain', 'SOW_DISCORD_COST_120', 0,
     'Game', 'SOW_DISCORD_COST',
     'SowDiscordOptions', 'MPAdvancedSowDiscordOptions',
     'SimpleSelectWindow', 0, 7200),
    ('SowDiscordDuration', 'LOC_SOW_DISCORD_DURATION_NAME', 'LOC_SOW_DISCORD_DURATION_DESCRIPTION',
     'SowDiscordDurationDomain', 'SOW_DISCORD_DURATION_10', 0,
     'Game', 'SOW_DISCORD_DURATION',
     'SowDiscordOptions', 'MPAdvancedSowDiscordOptions',
     'SimpleSelectWindow', 0, 7210),
    ('SowDiscordRelationshipHit', 'LOC_SOW_DISCORD_RELATIONSHIP_NAME', 'LOC_SOW_DISCORD_RELATIONSHIP_DESCRIPTION',
     'SowDiscordRelationshipDomain', 'SOW_DISCORD_RELATIONSHIP_60', 0,
     'Game', 'SOW_DISCORD_RELATIONSHIP_HIT',
     'SowDiscordOptions', 'MPAdvancedSowDiscordOptions',
     'SimpleSelectWindow', 0, 7220);
