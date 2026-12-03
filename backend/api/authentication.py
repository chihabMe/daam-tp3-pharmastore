from django.utils import timezone
from rest_framework import authentication, exceptions
from .models import UserSession


class SessionTokenAuthentication(authentication.BaseAuthentication):
    """
    Exercise 08: Token & Session Management.
    Authenticates requests using 'Bearer <token>' or 'Token <token>'
    against active, non-expired UserSession rows in PostgreSQL.
    """
    keyword_list = ('token', 'bearer')

    def authenticate(self, request):
        auth = request.headers.get('Authorization')
        if not auth:
            return None

        parts = auth.split()
        if not parts or parts[0].lower() not in self.keyword_list:
            return None

        if len(parts) == 1:
            raise exceptions.AuthenticationFailed('Invalid token header. No credentials provided.')
        if len(parts) > 2:
            raise exceptions.AuthenticationFailed('Invalid token header. Token string should not contain spaces.')

        token_key = parts[1]
        try:
            session = UserSession.objects.select_related('user').get(
                token=token_key,
                is_active=True,
            )
        except UserSession.DoesNotExist:
            raise exceptions.AuthenticationFailed('Invalid or logged-out session token.')

        if session.is_expired:
            session.is_active = False
            session.save(update_fields=['is_active'])
            raise exceptions.AuthenticationFailed('Session token has expired. Please sign in again.')

        if not session.user.is_active:
            raise exceptions.AuthenticationFailed('User account is inactive.')

        # Update last_seen timestamp
        UserSession.objects.filter(pk=session.pk).update(last_seen=timezone.now())
        request.user_session = session
        return (session.user, session)

    def authenticate_header(self, request):
        return 'Bearer'
