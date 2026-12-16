return {
    ["noPermission"] = {msg = "この操作を行う権限がありません。", type = "error"},
    ["noSelfIdentifier"] = {msg = "キャラクターIDが見つかりませんでした。", type = "error"},
    ["noTargetIdentifier"] = {msg = "キャラクターIDが見つかりませんでした。", type = "error"},
    ["invalidTargetId"] = {msg = "ターゲットIDが無効です。", type = "error"},
    ["playerHealed"] = {msg = "プレイヤーが治療されました。", type = "success"},
    ["noServerHeal"] = {msg = "サーバーを治療することはできません。", type = "error"},
    ["playerStatusFrozen"] = {msg = "プレイヤーのステータスが凍結されました。", type = "success"},
    ["playerStatusUnfrozen"] = {msg = "プレイヤーのステータスの凍結が解除されました。", type = "success"},
    ["noServerFreeze"] = {msg = "サーバーを凍結することはできません。", type = "error"},
    ["statusesReset"] = {msg = "プレイヤーの全ステータスをリセットしました。", type = "success"},

    ["stress1"] = {msg = "少しストレスを感じています。", type = "info"},
    ["stress2"] = {msg = "かなりストレスを感じています。", type = "error"},
    ["stress3"] = {msg = "非常にストレスを感じています。", type = "error"},
    ["stress4"] = {msg = "極度のストレスを感じています。", type = "error"},
    ["stress5"] = {msg = "危険なレベルのストレスを感じています。", type = "error"},
    ["stressRelieved"] = {msg = "少し気持ちが落ち着いた。", type = "success"},
    ["stressLevel"] = {msg = "現在のストレスレベルは%s%%です。", type = "info"},
    ["checkStressHelp"] = "現在のストレスレベルを確認する",

    ["hunger1"] = {msg = "お腹が鳴り始めています。", type = "info"},
    ["hunger2"] = {msg = "とてもお腹が空いています。", type = "error"},
    ["hunger3"] = {msg = "飢え死にしそうです。", type = "error"},
    ["hunger4"] = {msg = "餓死寸前です。", type = "error"},

    ["withdrawal1"] = {msg = "欲求が湧き上がってきました。", type = "info"},
    ["withdrawal2"] = {msg = "欲求を抑えるのが難しくなってきています。", type = "error"},
    ["withdrawal3"] = {msg = "禁断症状が出ています。", type = "error"},

    ["cold1"] = {msg = "寒くなってきました。", type = "info"},
    ["cold2"] = {msg = "寒さで震えています。", type = "error"},
    ["cold3"] = {msg = "凍えています。", type = "error"},
    ["cold4"] = {msg = "寒さで体の感覚がなくなってきました。", type = "error"},
    ["cold5"] = {msg = "凍死寸前です。", type = "error"},
    ["coldRelieved"] = {msg = "少し体が温まった。", type = "success"},

    ["poisoning1"] = {msg = "胃がむかむかしてきた。", type = "info"},
    ["poisoning2"] = {msg = "吐き気がする。", type = "error"},
    ["poisoning3"] = {msg = "ひどく中毒している。", type = "error"},
    ["poisoning4"] = {msg = "毒で体が限界に近づいている。", type = "error"},

    ["fumes1"] = {msg = "煙で喉がひりひりする。", type = "info"},
    ["fumes2"] = {msg = "煙で目に涙がにじむ。", type = "error"},
    ["fumes3"] = {msg = "煙で息が詰まりそうだ。", type = "error"},

    -- Dev command stuff
    ["invalidAmount"] = {msg = "無効な量です。", type = "error"},
    ["incorrectAction"] = {msg = "アクションの入力が正しくありません", type = "error"},
    ["statusSaved"] = {msg = "ステータスがデータベースに保存されました。", type = "success"},
}