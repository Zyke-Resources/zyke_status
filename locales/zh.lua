return {
    ["noPermission"] = {msg = "你没有权限执行此操作。", type = "error"},
    ["noSelfIdentifier"] = {msg = "无法找到你的角色标识。", type = "error"},
    ["noTargetIdentifier"] = {msg = "无法找到角色标识。", type = "error"},
    ["invalidTargetId"] = {msg = "目标ID无效。", type = "error"},
    ["playerHealed"] = {msg = "玩家已被治愈。", type = "success"},
    ["noServerHeal"] = {msg = "你无法治愈服务器。", type = "error"},
    ["playerStatusFrozen"] = {msg = "玩家状态已冻结。", type = "success"},
    ["playerStatusUnfrozen"] = {msg = "玩家状态已解冻。", type = "success"},
    ["noServerFreeze"] = {msg = "你无法冻结服务器。", type = "error"},
    ["statusesReset"] = {msg = "玩家的所有状态已重置。", type = "success"},

    ["stress1"] = {msg = "你感到有些紧张。", type = "info"},
    ["stress2"] = {msg = "你感到相当紧张。", type = "error"},
    ["stress3"] = {msg = "你感到非常紧张。", type = "error"},
    ["stress4"] = {msg = "你感到极度紧张。", type = "error"},
    ["stress5"] = {msg = "你的压力已达到危险水平。", type = "error"},
    ["stressRelieved"] = {msg = "你感觉放松了一些。", type = "success"},
    ["stressLevel"] = {msg = "你的紧张程度为%s%%。", type = "info"},
    ["checkStressHelp"] = "查看你当前的紧张程度",

    ["hunger1"] = {msg = "你的肚子开始咕咕叫了。", type = "info"},
    ["hunger2"] = {msg = "你非常饥饿。", type = "error"},
    ["hunger3"] = {msg = "你快要饿死了。", type = "error"},
    ["hunger4"] = {msg = "你正在因饥饿而濒临死亡。", type = "error"},

    ["withdrawal1"] = {msg = "你开始感到一阵渴求。", type = "info"},
    ["withdrawal2"] = {msg = "这种渴求越来越难以忽视。", type = "error"},
    ["withdrawal3"] = {msg = "你正在经历戒断反应。", type = "error"},

    ["cold1"] = {msg = "你开始感到冷了。", type = "info"},
    ["cold2"] = {msg = "你冻得瑟瑟发抖。", type = "error"},
    ["cold3"] = {msg = "你快冻僵了。", type = "error"},
    ["cold4"] = {msg = "你的身体冻得失去了知觉。", type = "error"},
    ["cold5"] = {msg = "你快要冻死了。", type = "error"},
    ["coldRelieved"] = {msg = "你感觉暖和了一些。", type = "success"},

    ["poisoning1"] = {msg = "你的胃在翻腾。", type = "info"},
    ["poisoning2"] = {msg = "你感到恶心想吐。", type = "error"},
    ["poisoning3"] = {msg = "你感觉中毒很深。", type = "error"},
    ["poisoning4"] = {msg = "你的身体正被毒素拖垮。", type = "error"},

    ["fumes1"] = {msg = "烟雾呛得你喉咙刺痛。", type = "info"},
    ["fumes2"] = {msg = "烟雾熏得你眼睛流泪。", type = "error"},
    ["fumes3"] = {msg = "你被烟雾呛得喘不过气。", type = "error"},

    -- Dev command stuff
    ["invalidAmount"] = {msg = "金额无效。", type = "error"},
    ["incorrectAction"] = {msg = "操作输入不正确", type = "error"},
    ["statusSaved"] = {msg = "状态已保存到数据库。", type = "success"},
}