from rest_framework.permissions import BasePermission, SAFE_METHODS


class IsPharmacist(BasePermission):
    """Allows access only to authenticated pharmacist users."""
    message = "Pharmacist privileges are required to manage store products."

    def has_permission(self, request, view):
        return bool(
            request.user
            and request.user.is_authenticated
            and getattr(request.user, 'role', None) == 'pharmacist'
        )


class IsPharmacistOrReadOnly(BasePermission):
    """Allows anyone to read products, but only pharmacists can create/edit/delete."""
    message = "Pharmacist privileges are required to modify store products."

    def has_permission(self, request, view):
        if request.method in SAFE_METHODS:
            return True
        return bool(
            request.user
            and request.user.is_authenticated
            and getattr(request.user, 'role', None) == 'pharmacist'
        )
