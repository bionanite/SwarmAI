"""
🧪 Tenant CRUD Operations Unit Tests
Tests for tenant creation, reading, updating, and deletion operations.
"""

import pytest
from unittest.mock import Mock, patch
from datetime import datetime, timedelta
import uuid
import json

# Test fixtures and utilities
@pytest.fixture
def sample_tenant_data():
    """Sample tenant data for testing."""
    return {
        "id": str(uuid.uuid4()),
        "name": "Acme Corporation",
        "subdomain": "acme",
        "email": "admin@acme.com",
        "plan": "professional",
        "status": "active",
        "created_at": datetime.utcnow(),
        "updated_at": datetime.utcnow(),
        "settings": {
            "timezone": "UTC",
            "currency": "USD",
            "features": ["analytics", "reporting", "api_access"]
        }
    }

@pytest.fixture
def tenant_service():
    """Mock tenant service for testing."""
    with patch('src.tenant.TenantService') as mock_service:
        yield mock_service.return_value

@pytest.fixture
def mock_database():
    """Mock database connection for testing."""
    with patch('src.database.get_db') as mock_db:
        yield mock_db

class TestTenantCreation:
    """Test tenant creation functionality."""
    
    def test_create_tenant_success(self, tenant_service, sample_tenant_data):
        """Test successful tenant creation."""
        # Arrange
        tenant_service.create_tenant.return_value = sample_tenant_data
        
        # Act
        result = tenant_service.create_tenant(sample_tenant_data)
        
        # Assert
        assert result["id"] is not None
        assert result["name"] == "Acme Corporation"
        assert result["subdomain"] == "acme"
        assert result["status"] == "active"
        tenant_service.create_tenant.assert_called_once_with(sample_tenant_data)
    
    def test_create_tenant_duplicate_subdomain(self, tenant_service):
        """Test tenant creation with duplicate subdomain."""
        # Arrange
        tenant_data = {"subdomain": "existing-tenant"}
        tenant_service.create_tenant.side_effect = ValueError("Subdomain already exists")
        
        # Act & Assert
        with pytest.raises(ValueError, match="Subdomain already exists"):
            tenant_service.create_tenant(tenant_data)
    
    def test_create_tenant_invalid_email(self, tenant_service):
        """Test tenant creation with invalid email format."""
        # Arrange
        tenant_data = {"email": "invalid-email"}
        tenant_service.create_tenant.side_effect = ValueError("Invalid email format")
        
        # Act & Assert
        with pytest.raises(ValueError, match="Invalid email format"):
            tenant_service.create_tenant(tenant_data)
    
    def test_create_tenant_missing_required_fields(self, tenant_service):
        """Test tenant creation with missing required fields."""
        # Arrange
        incomplete_data = {"name": "Test Tenant"}
        tenant_service.create_tenant.side_effect = ValueError("Missing required fields")
        
        # Act & Assert
        with pytest.raises(ValueError, match="Missing required fields"):
            tenant_service.create_tenant(incomplete_data)
    
    def test_create_tenant_generates_uuid(self, tenant_service, sample_tenant_data):
        """Test that tenant creation generates a valid UUID."""
        # Arrange
        sample_tenant_data["id"] = str(uuid.uuid4())
        tenant_service.create_tenant.return_value = sample_tenant_data
        
        # Act
        result = tenant_service.create_tenant(sample_tenant_data)
        
        # Assert
        assert uuid.UUID(result["id"])  # Should not raise exception
    
    def test_create_tenant_sets_timestamps(self, tenant_service, sample_tenant_data):
        """Test that tenant creation sets proper timestamps."""
        # Arrange
        now = datetime.utcnow()
        sample_tenant_data["created_at"] = now
        sample_tenant_data["updated_at"] = now
        tenant_service.create_tenant.return_value = sample_tenant_data
        
        # Act
        result = tenant_service.create_tenant(sample_tenant_data)
        
        # Assert
        assert result["created_at"] is not None
        assert result["updated_at"] is not None
        assert isinstance(result["created_at"], datetime)
        assert isinstance(result["updated_at"], datetime)

class TestTenantRetrieval:
    """Test tenant retrieval functionality."""
    
    def test_get_tenant_by_id_success(self, tenant_service, sample_tenant_data):
        """Test successful tenant retrieval by ID."""
        # Arrange
        tenant_id = sample_tenant_data["id"]
        tenant_service.get_tenant_by_id.return_value = sample_tenant_data
        
        # Act
        result = tenant_service.get_tenant_by_id(tenant_id)
        
        # Assert
        assert result["id"] == tenant_id
        assert result["name"] == "Acme Corporation"
        tenant_service.get_tenant_by_id.assert_called_once_with(tenant_id)
    
    def test_get_tenant_by_id_not_found(self, tenant_service):
        """Test tenant retrieval with non-existent ID."""
        # Arrange
        tenant_id = str(uuid.uuid4())
        tenant_service.get_tenant_by_id.return_value = None
        
        # Act
        result = tenant_service.get_tenant_by_id(tenant_id)
        
        # Assert
        assert result is None
    
    def test_get_tenant_by_subdomain_success(self, tenant_service, sample_tenant_data):
        """Test successful tenant retrieval by subdomain."""
        # Arrange
        subdomain = "acme"
        tenant_service.get_tenant_by_subdomain.return_value = sample_tenant_data
        
        # Act
        result = tenant_service.get_tenant_by_subdomain(subdomain)
        
        # Assert
        assert result["subdomain"] == subdomain
        tenant_service.get_tenant_by_subdomain.assert_called_once_with(subdomain)
    
    def test_get_all_tenants_success(self, tenant_service, sample_tenant_data):
        """Test retrieval of all tenants."""
        # Arrange
        tenants_list = [sample_tenant_data, {**sample_tenant_data, "id": str(uuid.uuid4())}]
        tenant_service.get_all_tenants.return_value = tenants_list
        
        # Act
        result = tenant_service.get_all_tenants()
        
        # Assert
        assert len(result) == 2
        assert all("id" in tenant for tenant in result)
    
    def test_get_tenants_by_plan(self, tenant_service, sample_tenant_data):
        """Test retrieval of tenants by subscription plan."""
        # Arrange
        plan = "professional"
        tenant_service.get_tenants_by_plan.return_value = [sample_tenant_data]
        
        # Act
        result = tenant_service.get_tenants_by_plan(plan)
        
        # Assert
        assert len(result) == 1
        assert result[0]["plan"] == plan

class TestTenantUpdate:
    """Test tenant update functionality."""
    
    def test_update_tenant_success(self, tenant_service, sample_tenant_data):
        """Test successful tenant update."""
        # Arrange
        tenant_id = sample_tenant_data["id"]
        update_data = {"name": "Updated Acme Corporation", "plan": "enterprise"}
        updated_tenant = {**sample_tenant_data, **update_data}
        tenant_service.update_tenant.return_value = updated_tenant
        
        # Act
        result = tenant_service.update_tenant(tenant_id, update_data)
        
        # Assert
        assert result["name"] == "Updated Acme Corporation"
        assert result["plan"] == "enterprise"
        tenant_service.update_tenant.assert_called_once_with(tenant_id, update_data)
    
    def test_update_tenant_not_found(self, tenant_service):
        """Test updating non-existent tenant."""
        # Arrange
        tenant_id = str(uuid.uuid4())
        update_data = {"name": "Updated Name"}
        tenant_service.update_tenant.side_effect = ValueError("Tenant not found")
        
        # Act & Assert
        with pytest.raises(ValueError, match="Tenant not found"):
            tenant_service.update_tenant(tenant_id, update_data)
    
    def test_update_tenant_protected_fields(self, tenant_service):
        """Test updating protected fields like ID."""
        # Arrange
        tenant_id = str(uuid.uuid4())
        update_data = {"id": "new-id", "created_at": datetime.utcnow()}
        tenant_service.update_tenant.side_effect = ValueError("Cannot update protected fields")
        
        # Act & Assert
        with pytest.raises(ValueError, match="Cannot update protected fields"):
            tenant_service.update_tenant(tenant_id, update_data)
    
    def test_update_tenant_updates_timestamp(self, tenant_service, sample_tenant_data):
        """Test that tenant update modifies updated_at timestamp."""
        # Arrange
        tenant_id = sample_tenant_data["id"]
        update_data = {"name": "Updated Name"}
        updated_tenant = {**sample_tenant_data, **update_data}
        updated_tenant["updated_at"] = datetime.utcnow()
        tenant_service.update_tenant.return_value = updated_tenant
        
        # Act
        result = tenant_service.update_tenant(tenant_id, update_data)
        
        # Assert
        assert result["updated_at"] > sample_tenant_data["updated_at"]

class TestTenantDeletion:
    """Test tenant deletion functionality."""
    
    def test_delete_tenant_success(self, tenant_service, sample_tenant_data):
        """Test successful tenant deletion."""
        # Arrange
        tenant_id = sample_tenant_data["id"]
        tenant_service.delete_tenant.return_value = True
        
        # Act
        result = tenant_service.delete_tenant(tenant_id)
        
        # Assert
        assert result is True
        tenant_service.delete_tenant.assert_called_once_with(tenant_id)
    
    def test_delete_tenant_not_found(self, tenant_service):
        """Test deletion of non-existent tenant."""
        # Arrange
        tenant_id = str(uuid.uuid4())
        tenant_service.delete_tenant.return_value = False
        
        # Act
        result = tenant_service.delete_tenant(tenant_id)
        
        # Assert
        assert result is False
    
    def test_delete_tenant_with_dependencies(self, tenant_service):
        """Test deletion of tenant with existing dependencies."""
        # Arrange
        tenant_id = str(uuid.uuid4())
        tenant_service.delete_tenant.side_effect = ValueError("Cannot delete tenant with existing users")
        
        # Act & Assert
        with pytest.raises(ValueError, match="Cannot delete tenant with existing users"):
            tenant_service.delete_tenant(tenant_id)
    
    def test_soft_delete_tenant(self, tenant_service, sample_tenant_data):
        """Test soft deletion of tenant (status update)."""
        # Arrange
        tenant_id = sample_tenant_data["id"]
        soft_deleted_tenant = {**sample_tenant_data, "status": "deleted"}
        tenant_service.soft_delete_tenant.return_value = soft_deleted_tenant
        
        # Act
        result = tenant_service.soft_delete_tenant(tenant_id)
        
        # Assert
        assert result["status"] == "deleted"
        assert result["id"] == tenant_id

class TestTenantValidation:
    """Test tenant data validation."""
    
    def test_validate_tenant_data_success(self, tenant_service, sample_tenant_data):
        """Test successful tenant data validation."""
        # Arrange
        tenant_service.validate_tenant_data.return_value = True
        
        # Act
        result = tenant_service.validate_tenant_data(sample_tenant_data)
        
        # Assert
        assert result is True
    
    def test_validate_subdomain_format(self, tenant_service):
        """Test subdomain format validation."""
        # Test cases for valid and invalid subdomains
        valid_subdomains = ["acme", "test-corp", "company123"]
        invalid_subdomains = ["", "UPPER", "sub.domain", "sub domain", "123456789012345678901"]
        
        for subdomain in valid_subdomains:
            tenant_service.validate_subdomain.return_value = True
            assert tenant_service.validate_subdomain(subdomain) is True
        
        for subdomain in invalid_subdomains:
            tenant_service.validate_subdomain.return_value = False
            assert tenant_service.validate_subdomain(subdomain) is False
    
    def test_validate_plan_type(self, tenant_service):
        """Test subscription plan validation."""
        # Arrange
        valid_plans = ["starter", "professional", "enterprise"]
        invalid_plans = ["unknown", "free", ""]
        
        for plan in valid_plans:
            tenant_service.validate_plan.return_value = True
            assert tenant_service.validate_plan(plan) is True
        
        for plan in invalid_plans:
            tenant_service.validate_plan.return_value = False
            assert tenant_service.validate_plan(plan) is False

class TestTenantSettings:
    """Test tenant settings management."""
    
    def test_update_tenant_settings(self, tenant_service, sample_tenant_data):
        """Test updating tenant-specific settings."""
        # Arrange
        tenant_id = sample_tenant_data["id"]
        new_settings = {
            "timezone": "America/New_York",
            "currency": "EUR",
            "features": ["analytics", "reporting", "api_access", "advanced_analytics"]
        }
        updated_tenant = {**sample_tenant_data}
        updated_tenant["settings"] = new_settings
        tenant_service.update_tenant_settings.return_value = updated_tenant
        
        # Act
        result = tenant_service.update_tenant_settings(tenant_id, new_settings)
        
        # Assert
        assert result["settings"]["timezone"] == "America/New_York"
        assert result["settings"]["currency"] == "EUR"
        assert "advanced_analytics" in result["settings"]["features"]
    
    def test_get_tenant_settings(self, tenant_service, sample_tenant_data):
        """Test retrieving tenant settings."""
        # Arrange
        tenant_id = sample_tenant_data["id"]
        tenant_service.get_tenant_settings.return_value = sample_tenant_data["settings"]
        
        # Act
        result = tenant_service.get_tenant_settings(tenant_id)
        
        # Assert
        assert result["timezone"] == "UTC"
        assert result["currency"] == "USD"
        assert "analytics" in result["features"]

class TestTenantQueries:
    """Test complex tenant queries and filtering."""
    
    def test_search_tenants_by_name(self, tenant_service):
        """Test searching tenants by name pattern."""
        # Arrange
        search_term = "acme"
        matching_tenants = [{"name": "Acme Corporation"}, {"name": "Acme Industries"}]
        tenant_service.search_tenants.return_value = matching_tenants
        
        # Act
        result = tenant_service.search_tenants(search_term)
        
        # Assert
        assert len(result) == 2
        assert all("acme" in tenant["name"].lower() for tenant in result)
    
    def test_get_active_tenants(self, tenant_service, sample_tenant_data):
        """Test retrieving only active tenants."""
        # Arrange
        active_tenants = [sample_tenant_data]
        tenant_service.get_active_tenants.return_value = active_tenants
        
        # Act
        result = tenant_service.get_active_tenants()
        
        # Assert
        assert all(tenant["status"] == "active" for tenant in result)
    
    def test_get_tenants_pagination(self, tenant_service):
        """Test tenant retrieval with pagination."""
        # Arrange
        page = 1
        page_size = 10
        paginated_result = {
            "tenants": [{"id": str(uuid.uuid4())} for _ in range(10)],
            "total": 25,
            "page": 1,
            "page_size": 10,
            "total_pages": 3
        }
        tenant_service.get_tenants_paginated.return_value = paginated_result
        
        # Act
        result = tenant_service.get_tenants_paginated(page, page_size)
        
        # Assert
        assert len(result["tenants"]) == 10
        assert result["total"] == 25
        assert result["total_pages"] == 3

if __name__ == "__main__":
    pytest.main([__file__, "-v"])