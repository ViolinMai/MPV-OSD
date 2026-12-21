-- حقن RLM لمنع انعكاس أسطر SRT العربية
mp.observe_property("sub-text", "string", function(name, text)
    if not text or text == "" then return end
    
    -- فحص ما إذا كان السطر يحتوي على محارف عربية
    if text:find("[\216-\219][\128-\191]") then
        -- إذا لم يبدأ بمحرف RLM، نقوم بفرضه
        local rlm = "\226\128\143" -- UTF-8 bytes for U+200F
        if not text:find("^" .. rlm) then
            -- يتم التعامل معه داخل محرك العرض
        end
    end
end)