/*
 * =============================================================================
 *  SAN ANDREAS RP — Модуль аккаунтов, аутентификации bcrypt и сессий безопасности
 *  Файл:      gamemodes/modules/entities/mod_account.pwn
 *  Пункт:     ROADMAP [3.1] — Модуль аккаунтов и безопасности (entities/mod_account.pwn)
 *  Кодировка: Windows-1251 (CP1251) без BOM
 * =============================================================================
 */

#if defined _mod_account_included
    #endinput
#endif
#define _mod_account_included

#include <YSI_Coding\y_hooks>

// =============================================================================
//  1. КОНСТАНТЫ, ИДЕНТИФИКАТОРЫ ДИАЛОГОВ И ПАРАМЕТРЫ БЕЗОПАСНОСТИ
// =============================================================================

#define ACCOUNT_PASSWORD_MIN_LEN                (6)
#define ACCOUNT_PASSWORD_MAX_LEN                (32)
#define ACCOUNT_EMAIL_MAX_LEN                   (128)
#define ACCOUNT_BAN_REASON_MAX_LEN              (128)
#define ACCOUNT_IP_MAX_LEN                      (46)
#define ACCOUNT_HWID_MAX_LEN                    (65)
#define ACCOUNT_MAX_LOGIN_ATTEMPTS              (3)

#define DIALOG_ACC_BAN_NOTICE                   (1000)
#define DIALOG_ACC_NONRP_NICK                   (1001)
#define DIALOG_ACC_REGISTER_PASSWORD            (1002)
#define DIALOG_ACC_REGISTER_EMAIL               (1003)
#define DIALOG_ACC_LOGIN_PASSWORD               (1004)


// Событие успешной авторизации или завершения регистрации аккаунта
forward OnAccountAuthenticated(playerid, bool:isNewRegistration);

// Событие повторного отображения активного шага создания персонажа после входа в режим наблюдения
forward OnLobbyReshowCharacterWizard(playerid);

// =============================================================================
//  2. СТРУКТУРЫ ДАННЫХ И ИНКАПСУЛИРОВАННОЕ СОСТОЯНИЕ СЕССИЙ (static stock)
// =============================================================================

enum E_ACCOUNT_STATE
{
    ACC_STATE_NONE = 0,
    ACC_STATE_CHECKING_DB,
    ACC_STATE_AWAITING_REGISTER,
    ACC_STATE_AWAITING_EMAIL,
    ACC_STATE_HASHING_PASSWORD,
    ACC_STATE_AWAITING_LOGIN,
    ACC_STATE_VERIFYING_PASSWORD,
    ACC_STATE_AUTHENTICATED,
    ACC_STATE_KICK_PENDING
};

enum E_PLAYER_ACCOUNT
{
    E_ACCOUNT_STATE:E_ACC_STATE,
    E_ACC_DB_ID,
    E_ACC_SESSION_DB_ID,
    E_ACC_BOUND_CHAR_DB_ID,
    E_ACC_USERNAME[MAX_PLAYER_NAME + 1],
    E_ACC_PASSWORD_HASH[BCRYPT_HASH_LENGTH],
    E_ACC_TEMP_PASSWORD[ACCOUNT_PASSWORD_MAX_LEN + 1],
    E_ACC_EMAIL[ACCOUNT_EMAIL_MAX_LEN],
    E_ACC_ADMIN_LEVEL,
    bool:E_ACC_IS_BANNED,
    E_ACC_BAN_REASON[ACCOUNT_BAN_REASON_MAX_LEN],
    E_ACC_BAN_EXPIRES_AT,
    E_ACC_IP[ACCOUNT_IP_MAX_LEN],
    E_ACC_HWID[ACCOUNT_HWID_MAX_LEN],
    E_ACC_LOGIN_ATTEMPTS,
    E_ACC_CONNECTED_UNIX
};

static stock sPlayerAccounts[MAX_PLAYERS][E_PLAYER_ACCOUNT];
static stock bool:sPlayerLoginAudioActive[MAX_PLAYERS];
static stock sAccountSqlBuffer[1024];

// =============================================================================
//  3. ВНУТРЕННИЕ ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ И ДИАЛОГИ (static stock)
// =============================================================================

static stock Internal_ResetAccountSlot(playerid)
{
    sPlayerAccounts[playerid][E_ACC_STATE] = ACC_STATE_NONE;
    sPlayerAccounts[playerid][E_ACC_DB_ID] = 0;
    sPlayerAccounts[playerid][E_ACC_SESSION_DB_ID] = 0;
    sPlayerAccounts[playerid][E_ACC_BOUND_CHAR_DB_ID] = 0;
    sPlayerAccounts[playerid][E_ACC_USERNAME][0] = EOS;
    sPlayerAccounts[playerid][E_ACC_PASSWORD_HASH][0] = EOS;
    sPlayerAccounts[playerid][E_ACC_TEMP_PASSWORD][0] = EOS;
    sPlayerAccounts[playerid][E_ACC_EMAIL][0] = EOS;
    sPlayerAccounts[playerid][E_ACC_ADMIN_LEVEL] = 0;
    sPlayerAccounts[playerid][E_ACC_IS_BANNED] = false;
    sPlayerAccounts[playerid][E_ACC_BAN_REASON][0] = EOS;
    sPlayerAccounts[playerid][E_ACC_BAN_EXPIRES_AT] = 0;
    sPlayerAccounts[playerid][E_ACC_IP][0] = EOS;
    sPlayerAccounts[playerid][E_ACC_HWID][0] = EOS;
    sPlayerAccounts[playerid][E_ACC_LOGIN_ATTEMPTS] = 0;
    sPlayerAccounts[playerid][E_ACC_CONNECTED_UNIX] = 0;
    sPlayerLoginAudioActive[playerid] = false;
}

static stock bool:Internal_ValidateRpNickFormat(const nickname[])
{
    new const len = strlen(nickname);
    if (len < 5 || len > 24)
    {
        return false;
    }

    new Regex:rpRegex = Regex_New("^[A-Z][a-z]{1,11}_[A-Z][a-z]{1,11}$");
    if (rpRegex != Regex:0)
    {
        new const bool:matched = (Regex_Check(nickname, rpRegex) == 1);
        Regex_Delete(rpRegex);
        return matched;
    }

    // Резервная посимвольная проверка при недоступности дескриптора Regex
    new underscorePos = -1;
    for (new i = 0; i < len; i++)
    {
        new const ch = nickname[i];
        if (ch == '_')
        {
            if (underscorePos != -1 || i < 2 || i >= (len - 2))
            {
                return false;
            }
            underscorePos = i;
        }
        else if (i == 0 || i == (underscorePos + 1))
        {
            if (ch < 'A' || ch > 'Z')
            {
                return false;
            }
        }
        else
        {
            if (ch < 'a' || ch > 'z')
            {
                return false;
            }
        }
    }
    return (underscorePos != -1);
}

static stock bool:Internal_ValidateEmailFormat(const email[])
{
    new const len = strlen(email);
    if (len < 5 || len >= ACCOUNT_EMAIL_MAX_LEN)
    {
        return false;
    }

    new atPos = -1;
    new dotPos = -1;
    for (new i = 0; i < len; i++)
    {
        new const ch = email[i];
        if (ch <= ' ' || ch == '\'' || ch == '"' || ch == ';' || ch == '\\')
        {
            return false;
        }
        if (ch == '@')
        {
            if (atPos != -1 || i == 0)
            {
                return false;
            }
            atPos = i;
        }
        else if (ch == '.' && atPos != -1 && i > (atPos + 1))
        {
            dotPos = i;
        }
    }
    return (atPos > 0 && dotPos > (atPos + 1) && dotPos < (len - 1));
}

timer Account_DelayedKickTimer[450](playerid, expectedToken)
{
    if (!Config_ValidatePlayerToken(playerid, expectedToken))
    {
        return;
    }
    Kick(playerid);
}

static stock Internal_KickWithReasonDialog(playerid, dialogId, const title[], const body[])
{
    sPlayerAccounts[playerid][E_ACC_STATE] = ACC_STATE_KICK_PENDING;
    ShowPlayerDialog(playerid, dialogId, DIALOG_STYLE_MSGBOX, title, body, "Закрити", "");
    defer Account_DelayedKickTimer(playerid, Config_GetPlayerSessionToken(playerid));
}

static stock Internal_ShowRegisterPasswordDialog(playerid, const errorNotice[] = "")
{
    sPlayerAccounts[playerid][E_ACC_STATE] = ACC_STATE_AWAITING_REGISTER;

    new body[640];
    if (errorNotice[0] != EOS)
    {
        format(body, sizeof(body),
            "{FFFFFF}Ласкаво просимо до штату Сан-Андреас, {FFC800}%s{FFFFFF}!\n\nЦе ім'я персонажа вільне для реєстрації.\nПроєкт побудовано на чесній ринковій економіці, реалістичній вазі предметів та повній свободі дій.\n\n{FF4444}Помилка: %s{FFFFFF}\n\nПридумайте надійний пароль для захисту акаунта (від %d до %d символів):",
            sPlayerAccounts[playerid][E_ACC_USERNAME],
            errorNotice,
            ACCOUNT_PASSWORD_MIN_LEN,
            ACCOUNT_PASSWORD_MAX_LEN);
    }
    else
    {
        format(body, sizeof(body),
            "{FFFFFF}Ласкаво просимо до штату Сан-Андреас, {FFC800}%s{FFFFFF}!\n\nЦе ім'я персонажа вільне для реєстрації.\nПроєкт побудовано на чесній ринковій економіці, реалістичній вазі предметів та повній свободі дій.\n\nПридумайте надійний пароль для захисту акаунта (від %d до %d символів):",
            sPlayerAccounts[playerid][E_ACC_USERNAME],
            ACCOUNT_PASSWORD_MIN_LEN,
            ACCOUNT_PASSWORD_MAX_LEN);
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_ACC_REGISTER_PASSWORD,
        DIALOG_STYLE_PASSWORD,
        "{FFC800}SAN ANDREAS RP {FFFFFF}| Реєстрація акаунта (Крок 1/2)",
        body,
        "Реєстрація",
        "Скасувати");
}

static stock Internal_ShowRegisterEmailDialog(playerid, const errorNotice[] = "")
{
    sPlayerAccounts[playerid][E_ACC_STATE] = ACC_STATE_AWAITING_EMAIL;

    new body[576];
    if (errorNotice[0] != EOS)
    {
        format(body, sizeof(body),
            "{FFFFFF}Вкажіть електронну пошту для відновлення доступу до акаунта {FFC800}%s{FFFFFF}.\nЯкщо не бажаєте прив'язувати пошту зараз, натисніть \"Пропустити\".\n\n{FF4444}Помилка: %s{FFFFFF}\n\nВведіть коректну адресу email (наприклад: player@example.com):",
            sPlayerAccounts[playerid][E_ACC_USERNAME],
            errorNotice);
    }
    else
    {
        format(body, sizeof(body),
            "{FFFFFF}Вкажіть електронну пошту для відновлення доступу до акаунта {FFC800}%s{FFFFFF}.\nЯкщо не бажаєте прив'язувати пошту зараз, натисніть \"Пропустити\".\n\nВведіть коректну адресу email (наприклад: player@example.com):",
            sPlayerAccounts[playerid][E_ACC_USERNAME]);
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_ACC_REGISTER_EMAIL,
        DIALOG_STYLE_INPUT,
        "{FFC800}SAN ANDREAS RP {FFFFFF}| Прив'язка пошти (Крок 2/2)",
        body,
        "Далі",
        "Пропустити");
}

static stock Internal_ShowLoginPasswordDialog(playerid, const errorNotice[] = "")
{
    sPlayerAccounts[playerid][E_ACC_STATE] = ACC_STATE_AWAITING_LOGIN;

    new body[640];
    new const remainingAttempts = ACCOUNT_MAX_LOGIN_ATTEMPTS - sPlayerAccounts[playerid][E_ACC_LOGIN_ATTEMPTS];

    if (errorNotice[0] != EOS)
    {
        format(body, sizeof(body),
            "{FFFFFF}З поверненням до штату Сан-Андреас, {FFC800}%s{FFFFFF}!\nВаш акаунт зареєстрований у базі даних штату.\n\n{FF4444}%s (залишилось спроб: %d з %d){FFFFFF}\n\nВведіть пароль від акаунта для входу:",
            sPlayerAccounts[playerid][E_ACC_USERNAME],
            errorNotice,
            remainingAttempts,
            ACCOUNT_MAX_LOGIN_ATTEMPTS);
    }
    else
    {
        format(body, sizeof(body),
            "{FFFFFF}З поверненням до штату Сан-Андреас, {FFC800}%s{FFFFFF}!\nВаш акаунт зареєстрований у базі даних штату.\n\n{88CCFF}Доступно спроб входу: %d з %d{FFFFFF}\n\nВведіть пароль від акаунта для входу:",
            sPlayerAccounts[playerid][E_ACC_USERNAME],
            remainingAttempts,
            ACCOUNT_MAX_LOGIN_ATTEMPTS);
    }

    ShowPlayerDialog(
        playerid,
        DIALOG_ACC_LOGIN_PASSWORD,
        DIALOG_STYLE_PASSWORD,
        "{FFC800}SAN ANDREAS RP {FFFFFF}| Вхід в акаунт",
        body,
        "Увійти",
        "Скасувати");
}



static stock Internal_ReshowActiveAuthOrWizardDialog(playerid)
{
    switch (sPlayerAccounts[playerid][E_ACC_STATE])
    {
        case ACC_STATE_AWAITING_REGISTER:
        {
            Internal_ShowRegisterPasswordDialog(playerid);
        }
        case ACC_STATE_AWAITING_EMAIL:
        {
            Internal_ShowRegisterEmailDialog(playerid);
        }
        case ACC_STATE_AWAITING_LOGIN:
        {
            Internal_ShowLoginPasswordDialog(playerid);
        }
        case ACC_STATE_AUTHENTICATED:
        {
            if (sPlayerAccounts[playerid][E_ACC_BOUND_CHAR_DB_ID] <= 0)
            {
                CallLocalFunction("OnLobbyReshowCharacterWizard", "d", playerid);
            }
        }
        default:
        {
        }
    }
}

timer Account_SyncLobbyCameraAndDialog[150](playerid, expectedToken)
{
    if (!Config_ValidatePlayerToken(playerid, expectedToken))
    {
        return;
    }

    if (sPlayerAccounts[playerid][E_ACC_STATE] == ACC_STATE_KICK_PENDING)
    {
        return;
    }

    // Если персонаж уже создан/загружен и привязан к сессии — камера передается игроку
    if (sPlayerAccounts[playerid][E_ACC_STATE] == ACC_STATE_AUTHENTICATED &&
        sPlayerAccounts[playerid][E_ACC_BOUND_CHAR_DB_ID] > 0)
    {
        return;
    }

    SetPlayerInterior(playerid, 0);
    SetPlayerVirtualWorld(playerid, 0);
    InterpolateCameraPos(playerid, 1480.0, -1790.0, 58.0, 1480.0, -1715.0, 42.0, 25000, CAMERA_MOVE);
    InterpolateCameraLookAt(playerid, 1480.0, -1768.0, 18.0, 1480.0, -1660.0, 16.0, 25000, CAMERA_MOVE);

    Internal_ReshowActiveAuthOrWizardDialog(playerid);
}

static stock Internal_StartSessionRecord(playerid, bool:isNewRegistration)
{
    sPlayerAccounts[playerid][E_ACC_STATE] = ACC_STATE_AUTHENTICATED;
    sPlayerAccounts[playerid][E_ACC_TEMP_PASSWORD][0] = EOS;

    new const accountDbId = sPlayerAccounts[playerid][E_ACC_DB_ID];

    if (!isNewRegistration && DB_IsConnected() && accountDbId > 0)
    {
        new escIp[64];
        new escHwid[96];
        Bridge_EscapeJson(sPlayerAccounts[playerid][E_ACC_IP], escIp, sizeof(escIp));
        Bridge_EscapeJson(sPlayerAccounts[playerid][E_ACC_HWID], escHwid, sizeof(escHwid));

        format(sAccountSqlBuffer, sizeof(sAccountSqlBuffer),
            "{\"action\":\"create\",\"account_id\":%d,\"ip_address\":\"%s\",\"hwid_hash\":\"%s\"}",
            accountDbId,
            escIp,
            escHwid);
        Engine_RequestAsync(
            playerid,
            Config_GetPlayerSessionToken(playerid),
            "POST",
            "/auth/session",
            sAccountSqlBuffer,
            "OnAccountSessionCreatedInDb",
            "dd",
            playerid,
            Config_GetPlayerSessionToken(playerid));
    }

    new details[160];
    format(details, sizeof(details), "%s of account %s (ID: %d, IP: %s)",
        isNewRegistration ? ("Registration") : ("Login"),
        sPlayerAccounts[playerid][E_ACC_USERNAME],
        accountDbId,
        sPlayerAccounts[playerid][E_ACC_IP]);

    Audit_Log(
        0,
        isNewRegistration ? ("ACCOUNT_REGISTER") : ("ACCOUNT_LOGIN"),
        sPlayerAccounts[playerid][E_ACC_USERNAME],
        sPlayerAccounts[playerid][E_ACC_IP],
        0,
        1,
        details);

    CallLocalFunction("OnAccountAuthenticated", "dd", playerid, isNewRegistration ? 1 : 0);
}

static stock Internal_BeginPasswordHashing(playerid)
{
    sPlayerAccounts[playerid][E_ACC_STATE] = ACC_STATE_HASHING_PASSWORD;
    bcrypt_hash(
        playerid,
        "OnAccountPasswordHashed",
        sPlayerAccounts[playerid][E_ACC_TEMP_PASSWORD],
        BCRYPT_WORK_FACTOR,
        "d",
        Config_GetPlayerSessionToken(playerid));
}

// =============================================================================
//  4. АСИНХРОННЫЕ КОЛБЕКИ MYSQL И BCRYPT (forward / public)
// =============================================================================

forward OnPlayerStartLoginAudio(playerid, token);
public OnPlayerStartLoginAudio(playerid, token)
{
    if (!IsPlayerConnected(playerid) || gPlayerSessionToken[playerid] != token || !sPlayerLoginAudioActive[playerid])
    {
        return 0;
    }

    PlayAudioStreamForPlayer(playerid, LOGIN_AUDIO_STREAM_URL);
    return 1;
}

forward OnAccountLookupCompleted(playerid, sessionToken);
public OnAccountLookupCompleted(playerid, sessionToken)
{
    if (!Config_ValidatePlayerToken(playerid, sessionToken))
    {
        return 1;
    }

    if (!Bridge_RespOk())
    {
        Internal_KickWithReasonDialog(
            playerid,
            DIALOG_ACC_BAN_NOTICE,
            "{FF4444}SAN ANDREAS RP {FFFFFF}| Сервіс недоступний",
            "{FF4444}Центральний сервер авторизації тимчасово недоступний.{FFFFFF}\n\nСпробуйте підключитися повторно за кілька хвилин.");
        return 1;
    }

    new const rows = Bridge_RespArraySize("rows");
    if (rows <= 0)
    {
        Internal_ShowRegisterPasswordDialog(playerid);
        return 1;
    }

    new const accId = Bridge_RespArrayGetInt("rows", 0, "id", 0);
    new const adminLevel = Bridge_RespArrayGetInt("rows", 0, "admin_level", 0);
    new const isBannedInt = Bridge_RespArrayGetInt("rows", 0, "is_banned", 0);
    new const banExpiresUnix = Bridge_RespArrayGetInt("rows", 0, "ban_expires_unix", 0);

    Bridge_RespArrayGetString("rows", 0, "password_hash", sPlayerAccounts[playerid][E_ACC_PASSWORD_HASH], BCRYPT_HASH_LENGTH);
    Bridge_RespArrayGetString("rows", 0, "email", sPlayerAccounts[playerid][E_ACC_EMAIL], ACCOUNT_EMAIL_MAX_LEN);
    Bridge_RespArrayGetString("rows", 0, "ban_reason", sPlayerAccounts[playerid][E_ACC_BAN_REASON], ACCOUNT_BAN_REASON_MAX_LEN);

    sPlayerAccounts[playerid][E_ACC_DB_ID] = accId;
    sPlayerAccounts[playerid][E_ACC_ADMIN_LEVEL] = adminLevel;
    sPlayerAccounts[playerid][E_ACC_IS_BANNED] = (isBannedInt != 0);
    sPlayerAccounts[playerid][E_ACC_BAN_EXPIRES_AT] = banExpiresUnix;

    new const nowUnix = gettime();
    if (sPlayerAccounts[playerid][E_ACC_IS_BANNED])
    {
        if (banExpiresUnix > 0 && banExpiresUnix <= nowUnix)
        {
            sPlayerAccounts[playerid][E_ACC_IS_BANNED] = false;
            if (DB_IsConnected() && accId > 0)
            {
                format(sAccountSqlBuffer, sizeof(sAccountSqlBuffer),
                    "{\"target_account_id\":%d,\"punishment_type\":\"BAN_ANY\"}",
                    accId);
                Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/admin/unpunish", sAccountSqlBuffer);
            }
        }
        else
        {
            new banMsg[512];
            new banReasonText[ACCOUNT_BAN_REASON_MAX_LEN];
            if (sPlayerAccounts[playerid][E_ACC_BAN_REASON][0] != EOS)
            {
                format(banReasonText, sizeof(banReasonText), "%s", sPlayerAccounts[playerid][E_ACC_BAN_REASON]);
            }
            else
            {
                format(banReasonText, sizeof(banReasonText), "Порушення правил сервера");
            }

            if (banExpiresUnix > nowUnix)
            {
                new const hoursLeft = ((banExpiresUnix - nowUnix) / 3600) + 1;
                format(banMsg, sizeof(banMsg),
                    "{FF4444}Доступ до сервера тимчасово обмежено!{FFFFFF}\n\nАкаунт: {FFC800}%s{FFFFFF}\nПричина блокування: {FFAA00}%s{FFFFFF}\nЗалишилось часу: {88CCFF}~%d год.{FFFFFF}\nВаша IP-адреса: {AFAFAF}%s{FFFFFF}",
                    sPlayerAccounts[playerid][E_ACC_USERNAME],
                    banReasonText,
                    hoursLeft,
                    sPlayerAccounts[playerid][E_ACC_IP]);
            }
            else
            {
                format(banMsg, sizeof(banMsg),
                    "{FF4444}Ваш акаунт або пристрій заблоковано назавжди!{FFFFFF}\n\nАкаунт: {FFC800}%s{FFFFFF}\nПричина блокування: {FFAA00}%s{FFFFFF}\nВаша IP-адреса: {AFAFAF}%s{FFFFFF}",
                    sPlayerAccounts[playerid][E_ACC_USERNAME],
                    banReasonText,
                    sPlayerAccounts[playerid][E_ACC_IP]);
            }

            Internal_KickWithReasonDialog(
                playerid,
                DIALOG_ACC_BAN_NOTICE,
                "{FF4444}SAN ANDREAS RP {FFFFFF}| Доступ заблоковано",
                banMsg);
            return 1;
        }
    }

    new loadedUsername[MAX_PLAYER_NAME + 1];
    Bridge_RespArrayGetString("rows", 0, "username", loadedUsername, sizeof(loadedUsername));
    if (strcmp(loadedUsername, sPlayerAccounts[playerid][E_ACC_USERNAME], true) != 0)
    {
        sPlayerAccounts[playerid][E_ACC_DB_ID] = 0;
        sPlayerAccounts[playerid][E_ACC_PASSWORD_HASH][0] = EOS;
        Internal_ShowRegisterPasswordDialog(playerid);
        return 1;
    }

    Internal_ShowLoginPasswordDialog(playerid);
    return 1;
}

forward OnAccountPasswordHashed(playerid, sessionToken);
public OnAccountPasswordHashed(playerid, sessionToken)
{
    if (!Config_ValidatePlayerToken(playerid, sessionToken))
    {
        return 1;
    }

    bcrypt_get_hash(sPlayerAccounts[playerid][E_ACC_PASSWORD_HASH], BCRYPT_HASH_LENGTH);
    sPlayerAccounts[playerid][E_ACC_TEMP_PASSWORD][0] = EOS;

    if (strlen(sPlayerAccounts[playerid][E_ACC_PASSWORD_HASH]) < 55)
    {
        SendClientMessage(playerid, COLOR_UI_ERROR,
            "Системна помилка під час хешування пароля. Спробуйте ще раз.");
        Internal_ShowRegisterPasswordDialog(playerid, "Помилка генерації хешу bcrypt.");
        return 1;
    }

    if (!DB_IsConnected())
    {
        Internal_KickWithReasonDialog(
            playerid,
            DIALOG_ACC_BAN_NOTICE,
            "{FF4444}SAN ANDREAS RP {FFFFFF}| Сервіс недоступний",
            "{FF4444}Центральний сервер авторизації тимчасово недоступний.{FFFFFF}\n\nСпробуйте підключитися повторно за кілька хвилин.");
        return 1;
    }

    new escUser[64];
    new escHash[96];
    new escEmail[192];
    new escIp[64];
    new escHwid[96];
    Bridge_EscapeJson(sPlayerAccounts[playerid][E_ACC_USERNAME], escUser, sizeof(escUser));
    Bridge_EscapeJson(sPlayerAccounts[playerid][E_ACC_PASSWORD_HASH], escHash, sizeof(escHash));
    Bridge_EscapeJson(sPlayerAccounts[playerid][E_ACC_EMAIL], escEmail, sizeof(escEmail));
    Bridge_EscapeJson(sPlayerAccounts[playerid][E_ACC_IP], escIp, sizeof(escIp));
    Bridge_EscapeJson(sPlayerAccounts[playerid][E_ACC_HWID], escHwid, sizeof(escHwid));

    format(sAccountSqlBuffer, sizeof(sAccountSqlBuffer),
        "{\"username\":\"%s\",\"password_hash\":\"%s\",\"email\":\"%s\",\"ip_address\":\"%s\",\"hwid_hash\":\"%s\"}",
        escUser,
        escHash,
        escEmail,
        escIp,
        escHwid);

    Engine_RequestAsync(
        playerid,
        sessionToken,
        "POST",
        "/auth/register",
        sAccountSqlBuffer,
        "OnAccountRegisteredInDb",
        "dd",
        playerid,
        sessionToken);
    return 1;
}

forward OnAccountRegisteredInDb(playerid, sessionToken);
public OnAccountRegisteredInDb(playerid, sessionToken)
{
    if (!Config_ValidatePlayerToken(playerid, sessionToken))
    {
        return 1;
    }

    if (!Bridge_RespOk())
    {
        Internal_ShowRegisterPasswordDialog(playerid, "Не вдалося зареєструвати акаунт у системі. Спробуйте ще раз.");
        return 1;
    }

    new const insertedId = Bridge_RespGetInt("account_id", Bridge_RespInsertId());
    new const sessionId = Bridge_RespGetInt("session_id", 0);
    sPlayerAccounts[playerid][E_ACC_DB_ID] = insertedId;
    if (sessionId > 0)
    {
        sPlayerAccounts[playerid][E_ACC_SESSION_DB_ID] = sessionId;
    }

    SendClientMessage(playerid, COLOR_UI_SUCCESS,
        "Ваш акаунт успішно зареєстровано в базі даних штату! Переходимо до створення персонажа...");
    Internal_StartSessionRecord(playerid, true);
    return 1;
}

forward OnAccountPasswordVerified(playerid, bool:success, sessionToken);
public OnAccountPasswordVerified(playerid, bool:success, sessionToken)
{
    if (!Config_ValidatePlayerToken(playerid, sessionToken))
    {
        return 1;
    }

    if (!success)
    {
        sPlayerAccounts[playerid][E_ACC_LOGIN_ATTEMPTS]++;
        if (sPlayerAccounts[playerid][E_ACC_LOGIN_ATTEMPTS] >= ACCOUNT_MAX_LOGIN_ATTEMPTS)
        {
            new kickBody[384];
            format(kickBody, sizeof(kickBody),
                "{FF4444}Перевищено ліміт спроб введення пароля (%d з %d).{FFFFFF}\n\nЗ'єднання з сервером розірвано для захисту акаунта {FFC800}%s{FFFFFF}.\nСпробу несанкціонованого входу зафіксовано в журналі безпеки.",
                sPlayerAccounts[playerid][E_ACC_LOGIN_ATTEMPTS],
                ACCOUNT_MAX_LOGIN_ATTEMPTS,
                sPlayerAccounts[playerid][E_ACC_USERNAME]);

            Audit_Log(
                0,
                "LOGIN_BRUTEFORCE_KICK",
                sPlayerAccounts[playerid][E_ACC_USERNAME],
                sPlayerAccounts[playerid][E_ACC_IP],
                0,
                sPlayerAccounts[playerid][E_ACC_LOGIN_ATTEMPTS],
                "Disconnected after 3 failed password attempts in a row");

            Internal_KickWithReasonDialog(
                playerid,
                DIALOG_ACC_BAN_NOTICE,
                "{FF4444}SAN ANDREAS RP {FFFFFF}| Захист акаунта",
                kickBody);
            return 1;
        }

        Internal_ShowLoginPasswordDialog(playerid, "Невірний пароль!");
        return 1;
    }

    SendClientMessage(playerid, COLOR_UI_SUCCESS,
        "Вхід успішний! Завантаження даних персонажа...");
    Internal_StartSessionRecord(playerid, false);
    return 1;
}

forward OnAccountSessionCreatedInDb(playerid, sessionToken);
public OnAccountSessionCreatedInDb(playerid, sessionToken)
{
    if (!Config_ValidatePlayerToken(playerid, sessionToken))
    {
        return 1;
    }

    new const sessionDbId = Bridge_RespGetInt("session_id", Bridge_RespInsertId());
    if (sessionDbId > 0)
    {
        sPlayerAccounts[playerid][E_ACC_SESSION_DB_ID] = sessionDbId;
        if (sPlayerAccounts[playerid][E_ACC_BOUND_CHAR_DB_ID] > 0 && DB_IsConnected())
        {
            format(sAccountSqlBuffer, sizeof(sAccountSqlBuffer),
                "{\"action\":\"bind_char\",\"session_id\":%d,\"char_id\":%d}",
                sessionDbId,
                sPlayerAccounts[playerid][E_ACC_BOUND_CHAR_DB_ID]);
            Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/auth/session", sAccountSqlBuffer);
        }
    }
    return 1;
}

// =============================================================================
//  5. ПУБЛИЧНЫЙ API МОДУЛЯ АККАУНТОВ (Account_*)
// =============================================================================

stock bool:Account_IsLogged(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return false;
    }
    return (sPlayerAccounts[playerid][E_ACC_STATE] == ACC_STATE_AUTHENTICATED);
}

stock Account_GetId(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return 0;
    }
    return sPlayerAccounts[playerid][E_ACC_DB_ID];
}

stock Account_GetSessionDbId(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return 0;
    }
    return sPlayerAccounts[playerid][E_ACC_SESSION_DB_ID];
}

stock Account_GetAdminLevel(playerid)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return 0;
    }
    return sPlayerAccounts[playerid][E_ACC_ADMIN_LEVEL];
}

stock Account_SetAdminLevel(playerid, admin_level)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        return 0;
    }
    if (admin_level < 0)
    {
        admin_level = 0;
    }
    sPlayerAccounts[playerid][E_ACC_ADMIN_LEVEL] = admin_level;

    if (DB_IsConnected() && sPlayerAccounts[playerid][E_ACC_DB_ID] > 0)
    {
        format(sAccountSqlBuffer, sizeof(sAccountSqlBuffer),
            "{\"action\":\"set_admin_level\",\"account_id\":%d,\"admin_level\":%d}",
            sPlayerAccounts[playerid][E_ACC_DB_ID],
            admin_level);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/auth/session", sAccountSqlBuffer);
    }
    return 1;
}

stock Account_BindSessionCharId(playerid, char_db_id)
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || char_db_id <= 0)
    {
        return 0;
    }

    sPlayerAccounts[playerid][E_ACC_BOUND_CHAR_DB_ID] = char_db_id;
    new const sessionDbId = sPlayerAccounts[playerid][E_ACC_SESSION_DB_ID];

    if (DB_IsConnected() && sessionDbId > 0)
    {
        format(sAccountSqlBuffer, sizeof(sAccountSqlBuffer),
            "{\"action\":\"bind_char\",\"session_id\":%d,\"char_id\":%d}",
            sessionDbId,
            char_db_id);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/auth/session", sAccountSqlBuffer);
    }
    return 1;
}

stock Account_GetUsername(playerid, output[], len = sizeof(output))
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        output[0] = EOS;
        return 0;
    }
    format(output, len, "%s", sPlayerAccounts[playerid][E_ACC_USERNAME]);
    return 1;
}

stock Account_GetIp(playerid, output[], len = sizeof(output))
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        output[0] = EOS;
        return 0;
    }
    format(output, len, "%s", sPlayerAccounts[playerid][E_ACC_IP]);
    return 1;
}

stock Account_GetHwid(playerid, output[], len = sizeof(output))
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        output[0] = EOS;
        return 0;
    }
    format(output, len, "%s", sPlayerAccounts[playerid][E_ACC_HWID]);
    return 1;
}

stock Account_GetPasswordHash(playerid, output[], len = sizeof(output))
{
    if (playerid < 0 || playerid >= MAX_PLAYERS)
    {
        output[0] = EOS;
        return 0;
    }
    format(output, len, "%s", sPlayerAccounts[playerid][E_ACC_PASSWORD_HASH]);
    return 1;
}

stock bool:Account_UpdatePasswordHash(playerid, const new_hash[])
{
    if (playerid < 0 || playerid >= MAX_PLAYERS || !Account_IsLogged(playerid))
    {
        return false;
    }
    if (strlen(new_hash) < 55)
    {
        return false;
    }
    format(sPlayerAccounts[playerid][E_ACC_PASSWORD_HASH], BCRYPT_HASH_LENGTH, "%s", new_hash);

    if (DB_IsConnected() && sPlayerAccounts[playerid][E_ACC_DB_ID] > 0)
    {
        new escHash[96];
        Bridge_EscapeJson(sPlayerAccounts[playerid][E_ACC_PASSWORD_HASH], escHash, sizeof(escHash));
        format(sAccountSqlBuffer, sizeof(sAccountSqlBuffer),
            "{\"account_id\":%d,\"password_hash\":\"%s\"}",
            sPlayerAccounts[playerid][E_ACC_DB_ID],
            escHash);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/auth/password", sAccountSqlBuffer);
    }
    return true;
}

// =============================================================================
//  6. СИСТЕМНЫЕ ХУКИ И ОБРАБОТЧИКИ ДИАЛОГОВ (y_hooks)
// =============================================================================

hook OnGameModeInit()
{
    for (new i = 0; i < MAX_PLAYERS; i++)
    {
        Internal_ResetAccountSlot(i);
    }



    new const bool:validSample = Internal_ValidateRpNickFormat("Donald_Trump");
    new const bool:invalidSample = !Internal_ValidateRpNickFormat("bad_nick_123");

    printf("%s [Entities/Account] Account and session module initialized (RP nickname regex: %s, bcrypt cost = %d).",
        SERVER_LOG_PREFIX,
        (validSample && invalidSample) ? ("OK") : ("ERROR"),
        BCRYPT_WORK_FACTOR);
    return 1;
}

hook OnPlayerConnect(playerid)
{
    Internal_ResetAccountSlot(playerid);

    GetPlayerName(playerid, sPlayerAccounts[playerid][E_ACC_USERNAME], MAX_PLAYER_NAME + 1);
    GetPlayerIp(playerid, sPlayerAccounts[playerid][E_ACC_IP], ACCOUNT_IP_MAX_LEN);
    GPCI(playerid, sPlayerAccounts[playerid][E_ACC_HWID], ACCOUNT_HWID_MAX_LEN);
    sPlayerAccounts[playerid][E_ACC_CONNECTED_UNIX] = gettime();

    // Базовый профиль спавна на случай перехода из режима наблюдения
    SetSpawnInfo(playerid, NO_TEAM, 26, 1742.90, -1862.40, 13.57, 0.0);

    // Очистка чата при входе и вывод приветственного заголовка
    for (new line = 0; line < 15; line++)
    {
        SendClientMessage(playerid, -1, " ");
    }
    SendClientMessage(playerid, COLOR_SERVER_GOLD,
        "Ласкаво просимо до SAN ANDREAS RP | Чесний ринок, реалістична фізика та виживання!");

    // Отложенный запуск фонового аудиопотока (через 1000 мс после подключения)
    sPlayerLoginAudioActive[playerid] = true;
    SetTimerEx("OnPlayerStartLoginAudio", 1000, false, "dd", playerid, gPlayerSessionToken[playerid]);

    // 1. Валидация формата RP-ника First_Last через Pawn.Regex
    if (!Internal_ValidateRpNickFormat(sPlayerAccounts[playerid][E_ACC_USERNAME]))
    {
        new rejectMsg[512];
        format(rejectMsg, sizeof(rejectMsg),
            "{FF4444}Некоректний формат RP-імені (Non-RP нікнейм)!{FFFFFF}\n\nВаш поточний нікнейм: {FFC800}%s{FFFFFF}\n\nНа сервері діє суворий американський стандарт імені у форматі {66CC66}First_Last{FFFFFF} латиницею.\nПриклади коректних імен: {88CCFF}Donald_Trump{FFFFFF}, {88CCFF}John_Gotti{FFFFFF}, {88CCFF}Arthur_Morgan{FFFFFF}.\n\nЗмініть ім'я в лаунчері SA-MP / open.mp і підключіться знову.",
            sPlayerAccounts[playerid][E_ACC_USERNAME]);

        Internal_KickWithReasonDialog(
            playerid,
            DIALOG_ACC_NONRP_NICK,
            "{FF4444}SAN ANDREAS RP {FFFFFF}| Формат імені персонажа",
            rejectMsg);
        return 1;
    }

    // 2. Асинхронная проверка аккаунта и бана по нику, IP и HWID (или поиск в RAM-кеше)
    sPlayerAccounts[playerid][E_ACC_STATE] = ACC_STATE_CHECKING_DB;

    if (!DB_IsConnected())
    {
        Internal_KickWithReasonDialog(
            playerid,
            DIALOG_ACC_BAN_NOTICE,
            "{FF4444}SAN ANDREAS RP {FFFFFF}| Сервіс недоступний",
            "{FF4444}Центральний сервер авторизації тимчасово недоступний.{FFFFFF}\n\nСпробуйте підключитися повторно за кілька хвилин.");
        return 1;
    }

    new escUser[64];
    new escIp[64];
    new escHwid[96];
    Bridge_EscapeJson(sPlayerAccounts[playerid][E_ACC_USERNAME], escUser, sizeof(escUser));
    Bridge_EscapeJson(sPlayerAccounts[playerid][E_ACC_IP], escIp, sizeof(escIp));
    Bridge_EscapeJson(sPlayerAccounts[playerid][E_ACC_HWID], escHwid, sizeof(escHwid));

    format(sAccountSqlBuffer, sizeof(sAccountSqlBuffer),
        "{\"username\":\"%s\",\"ip_address\":\"%s\",\"hwid_hash\":\"%s\"}",
        escUser,
        escIp,
        escHwid);

    Engine_RequestAsync(
        playerid,
        Config_GetPlayerSessionToken(playerid),
        "POST",
        "/auth/lookup",
        sAccountSqlBuffer,
        "OnAccountLookupCompleted",
        "dd",
        playerid,
        Config_GetPlayerSessionToken(playerid));
    return 1;
}

hook OnPlayerRequestClass(playerid, classid)
{
    #pragma unused classid
    if (sPlayerAccounts[playerid][E_ACC_STATE] == ACC_STATE_KICK_PENDING)
    {
        TogglePlayerSpectating(playerid, true);
        return 0;
    }

    // Пока персонаж не создан / не загружен, переводим игрока в режим наблюдения (скрываем << >> Spawn)
    if (sPlayerAccounts[playerid][E_ACC_STATE] != ACC_STATE_AUTHENTICATED ||
        sPlayerAccounts[playerid][E_ACC_BOUND_CHAR_DB_ID] <= 0)
    {
        TogglePlayerSpectating(playerid, true);
        defer Account_SyncLobbyCameraAndDialog(playerid, Config_GetPlayerSessionToken(playerid));
        return 0;
    }
    return 1;
}

hook OnPlayerRequestSpawn(playerid)
{
    if (sPlayerAccounts[playerid][E_ACC_STATE] != ACC_STATE_AUTHENTICATED ||
        sPlayerAccounts[playerid][E_ACC_BOUND_CHAR_DB_ID] <= 0)
    {
        TogglePlayerSpectating(playerid, true);
        defer Account_SyncLobbyCameraAndDialog(playerid, Config_GetPlayerSessionToken(playerid));
        return Y_HOOKS_BREAK_RETURN_0;
    }
    return 1;
}

hook OnPlayerDisconnect(playerid, reason)
{
    new const sessionDbId = sPlayerAccounts[playerid][E_ACC_SESSION_DB_ID];
    new const charDbId = sPlayerAccounts[playerid][E_ACC_BOUND_CHAR_DB_ID];

    if (DB_IsConnected() && sessionDbId > 0)
    {
        format(sAccountSqlBuffer, sizeof(sAccountSqlBuffer),
            "{\"session_id\":%d,\"char_id\":%d,\"disconnect_reason\":%d}",
            sessionDbId,
            charDbId,
            reason);
        Engine_RequestAsync(INVALID_PLAYER_ID, 0, "POST", "/auth/disconnect", sAccountSqlBuffer);
    }

    sPlayerLoginAudioActive[playerid] = false;
    Internal_ResetAccountSlot(playerid);
    return 1;
}

hook OnPlayerSpawn(playerid)
{
    if (sPlayerLoginAudioActive[playerid] &&
        sPlayerAccounts[playerid][E_ACC_STATE] == ACC_STATE_AUTHENTICATED &&
        sPlayerAccounts[playerid][E_ACC_BOUND_CHAR_DB_ID] > 0)
    {
        StopAudioStreamForPlayer(playerid);
        sPlayerLoginAudioActive[playerid] = false;
    }
    return Y_HOOKS_CONTINUE_RETURN_1;
}

hook OnDialogResponse(playerid, dialogid, response, listitem, inputtext[])
{
    #pragma unused listitem
    switch (dialogid)
    {
        case DIALOG_ACC_BAN_NOTICE, DIALOG_ACC_NONRP_NICK:
        {
            Kick(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ACC_REGISTER_PASSWORD:
        {
            if (!response)
            {
                SendClientMessage(playerid, COLOR_UI_WARNING,
                    "Ви відмовилися від реєстрації акаунта. До зустрічі в штаті Сан-Андреас!");
                defer Account_DelayedKickTimer(playerid, Config_GetPlayerSessionToken(playerid));
                return Y_HOOKS_BREAK_RETURN_1;
            }

            new const passLen = strlen(inputtext);
            if (passLen < ACCOUNT_PASSWORD_MIN_LEN || passLen > ACCOUNT_PASSWORD_MAX_LEN)
            {
                Internal_ShowRegisterPasswordDialog(
                    playerid,
                    "Довжина пароля має бути від 6 до 32 символів!");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            for (new i = 0; i < passLen; i++)
            {
                if (inputtext[i] < 33 || inputtext[i] == '%')
                {
                    Internal_ShowRegisterPasswordDialog(
                        playerid,
                        "Пароль не може містити пробілів або керуючих символів!");
                    return Y_HOOKS_BREAK_RETURN_1;
                }
            }

            format(sPlayerAccounts[playerid][E_ACC_TEMP_PASSWORD], ACCOUNT_PASSWORD_MAX_LEN + 1, "%s", inputtext);
            Internal_ShowRegisterEmailDialog(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ACC_REGISTER_EMAIL:
        {
            if (!response)
            {
                // Игрок нажал «Пропустить» — регистрируем без E-Mail
                sPlayerAccounts[playerid][E_ACC_EMAIL][0] = EOS;
                Internal_BeginPasswordHashing(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (inputtext[0] == EOS)
            {
                sPlayerAccounts[playerid][E_ACC_EMAIL][0] = EOS;
                Internal_BeginPasswordHashing(playerid);
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (!Internal_ValidateEmailFormat(inputtext))
            {
                Internal_ShowRegisterEmailDialog(
                    playerid,
                    "Некоректний формат електронної пошти!");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            format(sPlayerAccounts[playerid][E_ACC_EMAIL], ACCOUNT_EMAIL_MAX_LEN, "%s", inputtext);
            Internal_BeginPasswordHashing(playerid);
            return Y_HOOKS_BREAK_RETURN_1;
        }

        case DIALOG_ACC_LOGIN_PASSWORD:
        {
            if (!response)
            {
                SendClientMessage(playerid, COLOR_UI_WARNING,
                    "Ви перервали процедуру входу. З'єднання розірвано.");
                defer Account_DelayedKickTimer(playerid, Config_GetPlayerSessionToken(playerid));
                return Y_HOOKS_BREAK_RETURN_1;
            }

            if (strlen(inputtext) < 1)
            {
                Internal_ShowLoginPasswordDialog(playerid, "Поле пароля не може бути порожнім!");
                return Y_HOOKS_BREAK_RETURN_1;
            }

            sPlayerAccounts[playerid][E_ACC_STATE] = ACC_STATE_VERIFYING_PASSWORD;
            bcrypt_verify(
                playerid,
                "OnAccountPasswordVerified",
                inputtext,
                sPlayerAccounts[playerid][E_ACC_PASSWORD_HASH],
                "d",
                Config_GetPlayerSessionToken(playerid));
            return Y_HOOKS_BREAK_RETURN_1;
        }
    }
    return Y_HOOKS_CONTINUE_RETURN_0;
}
