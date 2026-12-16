return {
    ["noPermission"] = {msg = "คุณไม่มีสิทธิ์ทำสิ่งนี้", type = "error"},
    ["noSelfIdentifier"] = {msg = "ไม่พบรหัสตัวละครของคุณ", type = "error"},
    ["noTargetIdentifier"] = {msg = "ไม่พบรหัสตัวละคร", type = "error"},
    ["invalidTargetId"] = {msg = "รหัสเป้าหมายไม่ถูกต้อง", type = "error"},
    ["playerHealed"] = {msg = "ผู้เล่นได้รับการรักษาแล้ว", type = "success"},
    ["noServerHeal"] = {msg = "คุณไม่สามารถรักษาเซิร์ฟเวอร์ได้", type = "error"},
    ["playerStatusFrozen"] = {msg = "สถานะผู้เล่นถูกแช่แข็งแล้ว", type = "success"},
    ["playerStatusUnfrozen"] = {msg = "สถานะผู้เล่นถูกปลดแช่แข็งแล้ว", type = "success"},
    ["noServerFreeze"] = {msg = "คุณไม่สามารถแช่แข็งเซิร์ฟเวอร์ได้", type = "error"},
    ["statusesReset"] = {msg = "รีเซ็ตสถานะทั้งหมดของผู้เล่นแล้ว", type = "success"},

    ["stress1"] = {msg = "คุณรู้สึกเครียดเล็กน้อย", type = "info"},
    ["stress2"] = {msg = "คุณรู้สึกค่อนข้างเครียด", type = "error"},
    ["stress3"] = {msg = "คุณรู้สึกเครียดมาก", type = "error"},
    ["stress4"] = {msg = "คุณรู้สึกเครียดอย่างสุดขีด", type = "error"},
    ["stress5"] = {msg = "คุณรู้สึกเครียดถึงขั้นวิกฤต", type = "error"},
    ["stressRelieved"] = {msg = "คุณรู้สึกสงบขึ้นเล็กน้อย", type = "success"},
    ["stressLevel"] = {msg = "ระดับความเครียดของคุณอยู่ที่ %s%%", type = "info"},
    ["checkStressHelp"] = "ตรวจสอบระดับความเครียดปัจจุบันของคุณ",

    ["hunger1"] = {msg = "ท้องของคุณเริ่มร้อง", type = "info"},
    ["hunger2"] = {msg = "คุณหิวมาก", type = "error"},
    ["hunger3"] = {msg = "คุณกำลังอดอาหาร", type = "error"},
    ["hunger4"] = {msg = "คุณกำลังจะตายเพราะอดอาหาร", type = "error"},

    ["withdrawal1"] = {msg = "คุณเริ่มรู้สึกโหยหา", type = "info"},
    ["withdrawal2"] = {msg = "ความอยากของคุณเริ่มยากที่จะต้านทาน", type = "error"},
    ["withdrawal3"] = {msg = "คุณกำลังมีอาการถอน", type = "error"},

    ["cold1"] = {msg = "คุณเริ่มรู้สึกหนาว", type = "info"},
    ["cold2"] = {msg = "คุณตัวสั่นเพราะความหนาว", type = "error"},
    ["cold3"] = {msg = "คุณหนาวจนแทบแข็ง", type = "error"},
    ["cold4"] = {msg = "ร่างกายของคุณเริ่มชาเพราะความหนาว", type = "error"},
    ["cold5"] = {msg = "คุณกำลังจะตายเพราะความหนาว", type = "error"},
    ["coldRelieved"] = {msg = "คุณรู้สึกอุ่นขึ้นเล็กน้อย", type = "success"},

    ["poisoning1"] = {msg = "ท้องไส้เริ่มปั่นป่วน", type = "info"},
    ["poisoning2"] = {msg = "คุณรู้สึกคลื่นไส้", type = "error"},
    ["poisoning3"] = {msg = "คุณรู้สึกว่าได้รับพิษรุนแรง", type = "error"},
    ["poisoning4"] = {msg = "ร่างกายของคุณกำลังทรุดลงเพราะพิษ", type = "error"},

    ["fumes1"] = {msg = "ไอระเหยแสบคอ", type = "info"},
    ["fumes2"] = {msg = "ตาของคุณน้ำตาไหลเพราะไอระเหย", type = "error"},
    ["fumes3"] = {msg = "คุณกำลังสำลักไอระเหย", type = "error"},

    -- Dev command stuff
    ["invalidAmount"] = {msg = "จำนวนไม่ถูกต้อง", type = "error"},
    ["incorrectAction"] = {msg = "การกระทำไม่ถูกต้อง", type = "error"},
    ["statusSaved"] = {msg = "สถานะถูกบันทึกลงฐานข้อมูลแล้ว", type = "success"},
}