# Authentication and account lifecycle

## SDK-backed operations

Color Hunt does not implement parallel HTTP auth logic. All operations pass
through `hosteday_godot`:

| Operation | SDK operation |
|---|---|
| Sign in | `Hosteday.auth.sign_in_with_email_and_password` |
| Register | `Hosteday.auth.create_user_with_email_and_password` |
| Forgot password | `Hosteday.auth.send_password_reset_email` |
| Reload user | `Hosteday.auth.reload` |
| Update profile | `Hosteday.auth.update_profile(name, email)` |
| Avatar | `Hosteday.auth.update_avatar(bytes, extension)` |
| Verify status | `Hosteday.auth.get_email_verification_status` |
| Resend verification | `Hosteday.auth.send_email_verification` |
| Current user reset email | `Hosteday.auth.send_current_user_password_reset_email` |
| Sign out | `Hosteday.auth.sign_out` |
| Delete account | `Hosteday.auth.delete_user` |

## Session flow

1. The SDK restores its session from `user://`.
2. Color Hunt attempts to reload `/api/user`.
3. HTTP 401 clears the session and opens authentication.
4. A 403 caused by server email-verification policy does not destroy a valid
   cached login; account actions display the server policy clearly.
5. Sign out and account deletion clear local session state and return to Login.

## Profile

Avatar bytes support JPG/JPEG/PNG/WebP and are limited to 5 MiB, matching the
Backend contract. Email changes may clear verification status on the server and
trigger a new verification email.

Deleting an account requires a confirmation dialog. The first button click
does not issue `DELETE /api/user`.

## Testing

The account UI tests use a mock service and validate scenes, input checks,
profile loading, email verification state, and profile updates. Backend/network
responses are not simulated as successful production authentication.
