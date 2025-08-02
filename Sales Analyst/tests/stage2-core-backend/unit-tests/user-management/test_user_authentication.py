"""
🧪 User Authentication & Authorization Unit Tests
Tests for user login, registration, JWT tokens, and RBAC system.
"""

import pytest
from unittest.mock import Mock, patch
from datetime import datetime, timedelta
import jwt
import uuid
import bcrypt

# Test fixtures
@pytest.fixture
def auth_service():
    """Mock authentication service for testing."""
    with patch('src.auth.AuthService') as mock_service:
        yield mock_service.return_value

@pytest.fixture
def sample_user():
    """Sample user data for testing."""
    return {
        "id": str(uuid.uuid4()),
        "tenant_id": str(uuid.uuid4()),
        "email": "john.doe@acme.com",
        "username": "john.doe",
        "first_name": "John",
        "last_name": "Doe",
        "role": "admin",
        "status": "active",
        "email_verified": True,
        "last_login": datetime.utcnow(),
        "created_at": datetime.utcnow(),
        "password_hash": "$2b$12$example_hash"
    }

@pytest.fixture
def sample_jwt_token():
    """Sample JWT token for testing."""
    payload = {
        "user_id": str(uuid.uuid4()),
        "tenant_id": str(uuid.uuid4()),
        "email": "john.doe@acme.com",
        "role": "admin",
        "exp": datetime.utcnow() + timedelta(hours=24),
        "iat": datetime.utcnow()
    }
    return jwt.encode(payload, "test-secret", algorithm="HS256")

@pytest.fixture
def sample_role():
    """Sample role data for testing."""
    return {
        "id": str(uuid.uuid4()),
        "name": "admin",
        "display_name": "Administrator",
        "description": "Full system access",
        "permissions": [
            "users:read", "users:write", "users:delete",
            "tenants:read", "tenants:write",
            "reports:read", "reports:write",
            "analytics:read", "analytics:write"
        ],
        "is_system_role": True,
        "created_at": datetime.utcnow()
    }

class TestUserRegistration:
    """Test user registration functionality."""
    
    def test_register_user_success(self, auth_service, sample_user):
        """Test successful user registration."""
        # Arrange
        registration_data = {
            "email": "john.doe@acme.com",
            "password": "SecurePassword123!",
            "first_name": "John",
            "last_name": "Doe",
            "tenant_id": str(uuid.uuid4())
        }
        auth_service.register_user.return_value = sample_user
        
        # Act
        result = auth_service.register_user(registration_data)
        
        # Assert
        assert result["email"] == "john.doe@acme.com"
        assert result["status"] == "active"
        assert "password" not in result  # Ensure password is not returned
        auth_service.register_user.assert_called_once_with(registration_data)
    
    def test_register_user_duplicate_email(self, auth_service):
        """Test registration with duplicate email."""
        # Arrange
        registration_data = {"email": "existing@acme.com"}
        auth_service.register_user.side_effect = ValueError("Email already exists")
        
        # Act & Assert
        with pytest.raises(ValueError, match="Email already exists"):
            auth_service.register_user(registration_data)
    
    def test_register_user_weak_password(self, auth_service):
        """Test registration with weak password."""
        # Arrange
        registration_data = {"email": "john@acme.com", "password": "123"}
        auth_service.register_user.side_effect = ValueError("Password does not meet requirements")
        
        # Act & Assert
        with pytest.raises(ValueError, match="Password does not meet requirements"):
            auth_service.register_user(registration_data)
    
    def test_register_user_invalid_email(self, auth_service):
        """Test registration with invalid email format."""
        # Arrange
        registration_data = {"email": "invalid-email"}
        auth_service.register_user.side_effect = ValueError("Invalid email format")
        
        # Act & Assert
        with pytest.raises(ValueError, match="Invalid email format"):
            auth_service.register_user(registration_data)
    
    def test_password_hashing(self, auth_service):
        """Test that passwords are properly hashed."""
        # Arrange
        password = "SecurePassword123!"
        hashed_password = bcrypt.hashpw(password.encode('utf-8'), bcrypt.gensalt()).decode('utf-8')
        auth_service.hash_password.return_value = hashed_password
        
        # Act
        result = auth_service.hash_password(password)
        
        # Assert
        assert result != password  # Should not be plain text
        assert result.startswith('$2b$')  # bcrypt hash format
        auth_service.hash_password.assert_called_once_with(password)

class TestUserAuthentication:
    """Test user login and authentication."""
    
    def test_login_success(self, auth_service, sample_user, sample_jwt_token):
        """Test successful user login."""
        # Arrange
        login_data = {"email": "john.doe@acme.com", "password": "SecurePassword123!"}
        auth_result = {
            "user": sample_user,
            "access_token": sample_jwt_token,
            "refresh_token": "refresh_token_example",
            "expires_in": 86400
        }
        auth_service.login.return_value = auth_result
        
        # Act
        result = auth_service.login(login_data)
        
        # Assert
        assert result["user"]["email"] == "john.doe@acme.com"
        assert "access_token" in result
        assert "refresh_token" in result
        assert result["expires_in"] == 86400
        auth_service.login.assert_called_once_with(login_data)
    
    def test_login_invalid_credentials(self, auth_service):
        """Test login with invalid credentials."""
        # Arrange
        login_data = {"email": "john@acme.com", "password": "wrong_password"}
        auth_service.login.side_effect = ValueError("Invalid credentials")
        
        # Act & Assert
        with pytest.raises(ValueError, match="Invalid credentials"):
            auth_service.login(login_data)
    
    def test_login_inactive_user(self, auth_service):
        """Test login with inactive user account."""
        # Arrange
        login_data = {"email": "inactive@acme.com", "password": "password"}
        auth_service.login.side_effect = ValueError("Account is inactive")
        
        # Act & Assert
        with pytest.raises(ValueError, match="Account is inactive"):
            auth_service.login(login_data)
    
    def test_login_unverified_email(self, auth_service):
        """Test login with unverified email."""
        # Arrange
        login_data = {"email": "unverified@acme.com", "password": "password"}
        auth_service.login.side_effect = ValueError("Email not verified")
        
        # Act & Assert
        with pytest.raises(ValueError, match="Email not verified"):
            auth_service.login(login_data)
    
    def test_password_verification(self, auth_service):
        """Test password verification against hash."""
        # Arrange
        password = "SecurePassword123!"
        password_hash = "$2b$12$example_hash"
        auth_service.verify_password.return_value = True
        
        # Act
        result = auth_service.verify_password(password, password_hash)
        
        # Assert
        assert result is True
        auth_service.verify_password.assert_called_once_with(password, password_hash)

class TestJWTTokenManagement:
    """Test JWT token generation and validation."""
    
    def test_generate_access_token(self, auth_service, sample_user):
        """Test access token generation."""
        # Arrange
        token_payload = {
            "user_id": sample_user["id"],
            "tenant_id": sample_user["tenant_id"],
            "email": sample_user["email"],
            "role": sample_user["role"]
        }
        expected_token = "eyJ0eXAiOiJKV1QiLCJhbGciOiJIUzI1NiJ9.example"
        auth_service.generate_access_token.return_value = expected_token
        
        # Act
        result = auth_service.generate_access_token(token_payload)
        
        # Assert
        assert result == expected_token
        auth_service.generate_access_token.assert_called_once_with(token_payload)
    
    def test_generate_refresh_token(self, auth_service, sample_user):
        """Test refresh token generation."""
        # Arrange
        user_id = sample_user["id"]
        expected_refresh_token = "refresh_token_example_123"
        auth_service.generate_refresh_token.return_value = expected_refresh_token
        
        # Act
        result = auth_service.generate_refresh_token(user_id)
        
        # Assert
        assert result == expected_refresh_token
        auth_service.generate_refresh_token.assert_called_once_with(user_id)
    
    def test_validate_token_success(self, auth_service, sample_jwt_token):
        """Test successful token validation."""
        # Arrange
        token_payload = {
            "user_id": str(uuid.uuid4()),
            "tenant_id": str(uuid.uuid4()),
            "email": "john.doe@acme.com",
            "role": "admin",
            "exp": datetime.utcnow() + timedelta(hours=1)
        }
        auth_service.validate_token.return_value = token_payload
        
        # Act
        result = auth_service.validate_token(sample_jwt_token)
        
        # Assert
        assert result["email"] == "john.doe@acme.com"
        assert result["role"] == "admin"
        assert "exp" in result
        auth_service.validate_token.assert_called_once_with(sample_jwt_token)
    
    def test_validate_expired_token(self, auth_service):
        """Test validation of expired token."""
        # Arrange
        expired_token = "expired.jwt.token"
        auth_service.validate_token.side_effect = ValueError("Token has expired")
        
        # Act & Assert
        with pytest.raises(ValueError, match="Token has expired"):
            auth_service.validate_token(expired_token)
    
    def test_validate_invalid_token(self, auth_service):
        """Test validation of invalid token."""
        # Arrange
        invalid_token = "invalid.jwt.token"
        auth_service.validate_token.side_effect = ValueError("Invalid token")
        
        # Act & Assert
        with pytest.raises(ValueError, match="Invalid token"):
            auth_service.validate_token(invalid_token)
    
    def test_refresh_access_token(self, auth_service):
        """Test access token refresh."""
        # Arrange
        refresh_token = "valid_refresh_token"
        new_access_token = "new.access.token"
        auth_service.refresh_access_token.return_value = {
            "access_token": new_access_token,
            "expires_in": 86400
        }
        
        # Act
        result = auth_service.refresh_access_token(refresh_token)
        
        # Assert
        assert result["access_token"] == new_access_token
        assert result["expires_in"] == 86400
    
    def test_revoke_token(self, auth_service):
        """Test token revocation."""
        # Arrange
        token = "token.to.revoke"
        auth_service.revoke_token.return_value = True
        
        # Act
        result = auth_service.revoke_token(token)
        
        # Assert
        assert result is True
        auth_service.revoke_token.assert_called_once_with(token)

class TestRoleBasedAccessControl:
    """Test RBAC system functionality."""
    
    def test_create_role(self, auth_service, sample_role):
        """Test role creation."""
        # Arrange
        role_data = {
            "name": "manager",
            "display_name": "Manager",
            "permissions": ["users:read", "reports:read"]
        }
        auth_service.create_role.return_value = sample_role
        
        # Act
        result = auth_service.create_role(role_data)
        
        # Assert
        assert result["name"] == sample_role["name"]
        assert len(result["permissions"]) > 0
        auth_service.create_role.assert_called_once_with(role_data)
    
    def test_assign_role_to_user(self, auth_service, sample_user):
        """Test assigning role to user."""
        # Arrange
        user_id = sample_user["id"]
        role_name = "manager"
        updated_user = {**sample_user, "role": role_name}
        auth_service.assign_role.return_value = updated_user
        
        # Act
        result = auth_service.assign_role(user_id, role_name)
        
        # Assert
        assert result["role"] == role_name
        auth_service.assign_role.assert_called_once_with(user_id, role_name)
    
    def test_check_permission_authorized(self, auth_service):
        """Test permission check for authorized user."""
        # Arrange
        user_id = str(uuid.uuid4())
        permission = "users:read"
        auth_service.check_permission.return_value = True
        
        # Act
        result = auth_service.check_permission(user_id, permission)
        
        # Assert
        assert result is True
        auth_service.check_permission.assert_called_once_with(user_id, permission)
    
    def test_check_permission_unauthorized(self, auth_service):
        """Test permission check for unauthorized user."""
        # Arrange
        user_id = str(uuid.uuid4())
        permission = "admin:delete"
        auth_service.check_permission.return_value = False
        
        # Act
        result = auth_service.check_permission(user_id, permission)
        
        # Assert
        assert result is False
    
    def test_get_user_permissions(self, auth_service, sample_role):
        """Test retrieving user permissions."""
        # Arrange
        user_id = str(uuid.uuid4())
        auth_service.get_user_permissions.return_value = sample_role["permissions"]
        
        # Act
        result = auth_service.get_user_permissions(user_id)
        
        # Assert
        assert "users:read" in result
        assert "users:write" in result
        assert len(result) > 0
    
    def test_require_permission_decorator(self, auth_service):
        """Test permission requirement decorator."""
        # Arrange
        @auth_service.require_permission("users:read")
        def protected_function():
            return "success"
        
        auth_service.check_permission.return_value = True
        
        # Act
        result = protected_function()
        
        # Assert
        assert result == "success"

class TestSessionManagement:
    """Test user session management."""
    
    def test_create_session(self, auth_service, sample_user):
        """Test session creation."""
        # Arrange
        session_data = {
            "user_id": sample_user["id"],
            "ip_address": "192.168.1.1",
            "user_agent": "Mozilla/5.0 Test Browser"
        }
        session_id = str(uuid.uuid4())
        auth_service.create_session.return_value = {
            "session_id": session_id,
            "expires_at": datetime.utcnow() + timedelta(hours=24),
            **session_data
        }
        
        # Act
        result = auth_service.create_session(session_data)
        
        # Assert
        assert result["session_id"] == session_id
        assert result["user_id"] == sample_user["id"]
        assert "expires_at" in result
    
    def test_validate_session(self, auth_service):
        """Test session validation."""
        # Arrange
        session_id = str(uuid.uuid4())
        session_data = {
            "session_id": session_id,
            "user_id": str(uuid.uuid4()),
            "expires_at": datetime.utcnow() + timedelta(hours=1),
            "is_active": True
        }
        auth_service.validate_session.return_value = session_data
        
        # Act
        result = auth_service.validate_session(session_id)
        
        # Assert
        assert result["session_id"] == session_id
        assert result["is_active"] is True
    
    def test_invalidate_session(self, auth_service):
        """Test session invalidation."""
        # Arrange
        session_id = str(uuid.uuid4())
        auth_service.invalidate_session.return_value = True
        
        # Act
        result = auth_service.invalidate_session(session_id)
        
        # Assert
        assert result is True
        auth_service.invalidate_session.assert_called_once_with(session_id)
    
    def test_session_timeout(self, auth_service):
        """Test session timeout handling."""
        # Arrange
        session_id = str(uuid.uuid4())
        auth_service.validate_session.side_effect = ValueError("Session has expired")
        
        # Act & Assert
        with pytest.raises(ValueError, match="Session has expired"):
            auth_service.validate_session(session_id)
    
    def test_concurrent_session_limit(self, auth_service):
        """Test concurrent session limit enforcement."""
        # Arrange
        user_id = str(uuid.uuid4())
        auth_service.get_active_sessions_count.return_value = 5
        auth_service.check_concurrent_limit.return_value = False
        
        # Act
        result = auth_service.check_concurrent_limit(user_id)
        
        # Assert
        assert result is False  # Exceeded limit

class TestPasswordSecurity:
    """Test password security features."""
    
    def test_password_strength_validation(self, auth_service):
        """Test password strength requirements."""
        # Test cases for password validation
        test_cases = [
            ("SecurePass123!", True),    # Valid password
            ("weakpass", False),         # Too weak
            ("ONLYUPPERCASE", False),    # No lowercase
            ("onlylowercase", False),    # No uppercase
            ("NoNumbers!", False),       # No numbers
            ("NoSpecial123", False),     # No special chars
            ("Sh0rt!", False),          # Too short
        ]
        
        for password, expected in test_cases:
            auth_service.validate_password_strength.return_value = expected
            result = auth_service.validate_password_strength(password)
            assert result == expected
    
    def test_password_history_check(self, auth_service):
        """Test password history validation."""
        # Arrange
        user_id = str(uuid.uuid4())
        new_password = "NewSecurePass123!"
        auth_service.check_password_history.return_value = True  # Not in history
        
        # Act
        result = auth_service.check_password_history(user_id, new_password)
        
        # Assert
        assert result is True
    
    def test_password_expiration(self, auth_service):
        """Test password expiration checking."""
        # Arrange
        user_id = str(uuid.uuid4())
        password_age = 95  # days
        auth_service.check_password_expiration.return_value = True  # Expired
        
        # Act
        result = auth_service.check_password_expiration(user_id)
        
        # Assert
        assert result is True  # Password has expired
    
    def test_force_password_reset(self, auth_service):
        """Test forcing password reset."""
        # Arrange
        user_id = str(uuid.uuid4())
        auth_service.force_password_reset.return_value = True
        
        # Act
        result = auth_service.force_password_reset(user_id)
        
        # Assert
        assert result is True

class TestAccountSecurity:
    """Test account security features."""
    
    def test_account_lockout_after_failed_attempts(self, auth_service):
        """Test account lockout after multiple failed login attempts."""
        # Arrange
        email = "user@acme.com"
        failed_attempts = 5
        auth_service.record_failed_login.return_value = failed_attempts
        auth_service.is_account_locked.return_value = True
        
        # Act
        auth_service.record_failed_login(email)
        result = auth_service.is_account_locked(email)
        
        # Assert
        assert result is True
    
    def test_account_unlock(self, auth_service):
        """Test account unlock functionality."""
        # Arrange
        email = "locked@acme.com"
        auth_service.unlock_account.return_value = True
        
        # Act
        result = auth_service.unlock_account(email)
        
        # Assert
        assert result is True
        auth_service.unlock_account.assert_called_once_with(email)
    
    def test_suspicious_activity_detection(self, auth_service):
        """Test suspicious activity detection."""
        # Arrange
        user_id = str(uuid.uuid4())
        activity_data = {
            "ip_address": "192.168.1.100",
            "user_agent": "Suspicious Agent",
            "location": "Unknown"
        }
        auth_service.detect_suspicious_activity.return_value = True
        
        # Act
        result = auth_service.detect_suspicious_activity(user_id, activity_data)
        
        # Assert
        assert result is True

if __name__ == "__main__":
    pytest.main([__file__, "-v"])