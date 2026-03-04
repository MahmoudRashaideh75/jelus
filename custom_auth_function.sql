CREATE OR REPLACE FUNCTION custom_authenticate (
    p_username IN VARCHAR2,
    p_password IN VARCHAR2
) RETURN BOOLEAN
IS
    v_user_password SEC_USERS.USER_PASSWORD%TYPE;
    v_status        SEC_USERS.STATUS%TYPE;
BEGIN
    -- Look up the user's password and status
    BEGIN
        SELECT USER_PASSWORD, STATUS
          INTO v_user_password, v_status
          FROM SEC_USERS
         WHERE UPPER(USER_NAME) = UPPER(p_username);
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            -- User does not exist
            RETURN FALSE;
    END;

    -- Check if the status is active (Assuming 1 = Active)
    IF v_status != 1 THEN
        -- User is inactive
        RETURN FALSE;
    END IF;

    -- Compare the provided password with the stored password
    -- Note: In production, passwords should be hashed!
    -- This code assumes plain text or that p_password was pre-hashed by the APEX login process.
    IF p_password = v_user_password THEN
        RETURN TRUE;
    ELSE
        RETURN FALSE;
    END IF;
END custom_authenticate;
/
