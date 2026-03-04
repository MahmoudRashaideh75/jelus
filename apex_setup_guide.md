# Oracle APEX Custom User Login Setup

This guide will walk you through creating a custom authentication scheme and login page for Oracle APEX using the `SEC_USERS` table.

## Prerequisites

1. Access to the Oracle database schema where the `SEC_USERS` table resides.
2. Oracle APEX Application Builder access.
3. The table definition is assumed to be as follows:
   - `SEC_USERS` (
       `USER_ID` NUMBER(15,0) NOT NULL,
       `USER_NAME` VARCHAR2(200 BYTE) NOT NULL,
       `USER_PASSWORD` VARCHAR2(200 BYTE) NOT NULL,
       `STATUS` NUMBER(1,0) NOT NULL,
       ...
     )

## Step 1: Create the Authentication Function

Before configuring APEX, you need a PL/SQL function in your database schema to validate the username and password against the `SEC_USERS` table.

Run the script located in `custom_auth_function.sql` in your database:

```sql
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
    -- Note: In production, passwords should be hashed (e.g., using DBMS_CRYPTO or APEX_UTIL.GET_HASH)!
    IF p_password = v_user_password THEN
        RETURN TRUE;
    ELSE
        RETURN FALSE;
    END IF;
END custom_authenticate;
/
```

**Security Note:** Storing plain text passwords is a significant security risk. You should hash passwords before storing them in `SEC_USERS.USER_PASSWORD` and hash `p_password` in `custom_authenticate` before comparison.

## Step 2: Configure APEX Authentication Scheme

1. Go to your Application in **APEX Application Builder**.
2. Click on **Shared Components**.
3. Under **Security**, click on **Authentication Schemes**.
4. Click **Create**.
5. Select **Based on a pre-configured scheme from the gallery** and click **Next**.
6. Provide a name, such as `Custom SEC_USERS Auth`.
7. Set the **Scheme Type** to **Custom**.
8. In the **Authentication Function Name** field, enter the name of the function you created:
   ```
   custom_authenticate
   ```
9. Click **Create Authentication Scheme**.
10. APEX will typically prompt you to make this the current authentication scheme for your application. If not, edit your newly created scheme and click **Make Current Scheme**.

## Step 3: Configure the Login Page

Usually, APEX generates a Login Page (typically Page 9999) when you create an application. If you don't have one, or want to create a new one:

1. Click **Create Page**.
2. Select **Login Page**.
3. Accept defaults or set your preferred page number and name, and click **Next**.
4. Set the Authentication Scheme to your custom scheme if prompted, and click **Create**.

Your Login Page is now configured to use the custom authentication scheme which, in turn, calls the `custom_authenticate` function that checks the `SEC_USERS` table.

## Step 4 (Optional): Store Additional User Attributes in Application Items

If you want to use fields like `FULL_NAME_P` or `COMPANY_ID_FK` throughout your application, you can create Application Items and populate them after successful login.

1. Create Application Items (e.g., `G_USER_FULL_NAME`, `G_USER_ROLE_ID`) in **Shared Components** -> **Application Items**.
2. Edit your **Custom Authentication Scheme**.
3. Look for **Post-Authentication Procedure Name** or the PL/SQL Code block for post-authentication.
4. You can create a procedure or enter PL/SQL to populate these items. For example:

```sql
PROCEDURE post_auth_set_items IS
BEGIN
    SELECT FULL_NAME_P, ROLE_ID_FK
      INTO :G_USER_FULL_NAME, :G_USER_ROLE_ID
      FROM SEC_USERS
     WHERE UPPER(USER_NAME) = UPPER(:APP_USER);
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        NULL;
END post_auth_set_items;
```
Then, put `post_auth_set_items` in the **Post-Authentication Procedure Name** field of your Authentication Scheme.
