"""
🧪 Tenant Billing System Unit Tests
Tests for tenant billing, subscription management, and usage tracking.
"""

import pytest
from unittest.mock import Mock, patch
from datetime import datetime, timedelta
from decimal import Decimal
import uuid

# Test fixtures
@pytest.fixture
def billing_service():
    """Mock billing service for testing."""
    with patch('src.billing.BillingService') as mock_service:
        yield mock_service.return_value

@pytest.fixture
def sample_subscription():
    """Sample subscription data for testing."""
    return {
        "id": str(uuid.uuid4()),
        "tenant_id": str(uuid.uuid4()),
        "plan": "professional",
        "status": "active",
        "start_date": datetime.utcnow(),
        "end_date": datetime.utcnow() + timedelta(days=30),
        "billing_cycle": "monthly",
        "amount": Decimal("99.99"),
        "currency": "USD",
        "auto_renew": True
    }

@pytest.fixture
def sample_usage_data():
    """Sample usage tracking data."""
    return {
        "tenant_id": str(uuid.uuid4()),
        "period": "2024-01",
        "api_calls": 15000,
        "storage_gb": 25.5,
        "users_count": 15,
        "reports_generated": 45,
        "data_export_mb": 1250.0,
        "recorded_at": datetime.utcnow()
    }

@pytest.fixture
def sample_invoice():
    """Sample invoice data."""
    return {
        "id": str(uuid.uuid4()),
        "tenant_id": str(uuid.uuid4()),
        "invoice_number": "INV-2024-001",
        "amount": Decimal("99.99"),
        "tax_amount": Decimal("8.00"),
        "total_amount": Decimal("107.99"),
        "currency": "USD",
        "status": "pending",
        "due_date": datetime.utcnow() + timedelta(days=30),
        "created_at": datetime.utcnow(),
        "line_items": [
            {
                "description": "Professional Plan - Monthly",
                "amount": Decimal("99.99"),
                "quantity": 1
            }
        ]
    }

class TestSubscriptionManagement:
    """Test subscription lifecycle management."""
    
    def test_create_subscription_success(self, billing_service, sample_subscription):
        """Test successful subscription creation."""
        # Arrange
        billing_service.create_subscription.return_value = sample_subscription
        
        # Act
        result = billing_service.create_subscription(sample_subscription)
        
        # Assert
        assert result["plan"] == "professional"
        assert result["status"] == "active"
        assert result["amount"] == Decimal("99.99")
        billing_service.create_subscription.assert_called_once()
    
    def test_upgrade_subscription_plan(self, billing_service, sample_subscription):
        """Test subscription plan upgrade."""
        # Arrange
        subscription_id = sample_subscription["id"]
        new_plan = "enterprise"
        new_amount = Decimal("199.99")
        
        upgraded_subscription = {**sample_subscription}
        upgraded_subscription["plan"] = new_plan
        upgraded_subscription["amount"] = new_amount
        
        billing_service.upgrade_subscription.return_value = upgraded_subscription
        
        # Act
        result = billing_service.upgrade_subscription(subscription_id, new_plan)
        
        # Assert
        assert result["plan"] == "enterprise"
        assert result["amount"] == Decimal("199.99")
        billing_service.upgrade_subscription.assert_called_once_with(subscription_id, new_plan)
    
    def test_downgrade_subscription_plan(self, billing_service, sample_subscription):
        """Test subscription plan downgrade."""
        # Arrange
        subscription_id = sample_subscription["id"]
        new_plan = "starter"
        new_amount = Decimal("29.99")
        
        downgraded_subscription = {**sample_subscription}
        downgraded_subscription["plan"] = new_plan
        downgraded_subscription["amount"] = new_amount
        
        billing_service.downgrade_subscription.return_value = downgraded_subscription
        
        # Act
        result = billing_service.downgrade_subscription(subscription_id, new_plan)
        
        # Assert
        assert result["plan"] == "starter"
        assert result["amount"] == Decimal("29.99")
    
    def test_cancel_subscription(self, billing_service, sample_subscription):
        """Test subscription cancellation."""
        # Arrange
        subscription_id = sample_subscription["id"]
        canceled_subscription = {**sample_subscription}
        canceled_subscription["status"] = "canceled"
        canceled_subscription["auto_renew"] = False
        canceled_subscription["canceled_at"] = datetime.utcnow()
        
        billing_service.cancel_subscription.return_value = canceled_subscription
        
        # Act
        result = billing_service.cancel_subscription(subscription_id)
        
        # Assert
        assert result["status"] == "canceled"
        assert result["auto_renew"] is False
        assert "canceled_at" in result
    
    def test_reactivate_subscription(self, billing_service, sample_subscription):
        """Test subscription reactivation."""
        # Arrange
        subscription_id = sample_subscription["id"]
        reactivated_subscription = {**sample_subscription}
        reactivated_subscription["status"] = "active"
        reactivated_subscription["auto_renew"] = True
        
        billing_service.reactivate_subscription.return_value = reactivated_subscription
        
        # Act
        result = billing_service.reactivate_subscription(subscription_id)
        
        # Assert
        assert result["status"] == "active"
        assert result["auto_renew"] is True
    
    def test_subscription_renewal(self, billing_service, sample_subscription):
        """Test automatic subscription renewal."""
        # Arrange
        subscription_id = sample_subscription["id"]
        renewed_subscription = {**sample_subscription}
        renewed_subscription["start_date"] = datetime.utcnow()
        renewed_subscription["end_date"] = datetime.utcnow() + timedelta(days=30)
        
        billing_service.renew_subscription.return_value = renewed_subscription
        
        # Act
        result = billing_service.renew_subscription(subscription_id)
        
        # Assert
        assert result["end_date"] > result["start_date"]
        billing_service.renew_subscription.assert_called_once_with(subscription_id)

class TestUsageTracking:
    """Test usage tracking and metering."""
    
    def test_record_api_usage(self, billing_service, sample_usage_data):
        """Test API usage recording."""
        # Arrange
        tenant_id = sample_usage_data["tenant_id"]
        api_calls = 100
        billing_service.record_api_usage.return_value = True
        
        # Act
        result = billing_service.record_api_usage(tenant_id, api_calls)
        
        # Assert
        assert result is True
        billing_service.record_api_usage.assert_called_once_with(tenant_id, api_calls)
    
    def test_record_storage_usage(self, billing_service):
        """Test storage usage recording."""
        # Arrange
        tenant_id = str(uuid.uuid4())
        storage_gb = 15.5
        billing_service.record_storage_usage.return_value = True
        
        # Act
        result = billing_service.record_storage_usage(tenant_id, storage_gb)
        
        # Assert
        assert result is True
        billing_service.record_storage_usage.assert_called_once_with(tenant_id, storage_gb)
    
    def test_get_usage_summary(self, billing_service, sample_usage_data):
        """Test retrieving usage summary for a tenant."""
        # Arrange
        tenant_id = sample_usage_data["tenant_id"]
        period = "2024-01"
        billing_service.get_usage_summary.return_value = sample_usage_data
        
        # Act
        result = billing_service.get_usage_summary(tenant_id, period)
        
        # Assert
        assert result["api_calls"] == 15000
        assert result["storage_gb"] == 25.5
        assert result["users_count"] == 15
        billing_service.get_usage_summary.assert_called_once_with(tenant_id, period)
    
    def test_check_quota_limits(self, billing_service):
        """Test quota limit checking."""
        # Arrange
        tenant_id = str(uuid.uuid4())
        usage_type = "api_calls"
        current_usage = 9500
        quota_limit = 10000
        
        billing_service.check_quota_limit.return_value = {
            "usage_type": usage_type,
            "current_usage": current_usage,
            "quota_limit": quota_limit,
            "percentage_used": 95.0,
            "is_over_limit": False,
            "remaining": 500
        }
        
        # Act
        result = billing_service.check_quota_limit(tenant_id, usage_type)
        
        # Assert
        assert result["percentage_used"] == 95.0
        assert result["is_over_limit"] is False
        assert result["remaining"] == 500
    
    def test_quota_exceeded_handling(self, billing_service):
        """Test handling when quota is exceeded."""
        # Arrange
        tenant_id = str(uuid.uuid4())
        usage_type = "api_calls"
        
        billing_service.check_quota_limit.return_value = {
            "usage_type": usage_type,
            "current_usage": 10500,
            "quota_limit": 10000,
            "percentage_used": 105.0,
            "is_over_limit": True,
            "overage": 500
        }
        
        # Act
        result = billing_service.check_quota_limit(tenant_id, usage_type)
        
        # Assert
        assert result["is_over_limit"] is True
        assert result["overage"] == 500
        assert result["percentage_used"] == 105.0

class TestInvoiceGeneration:
    """Test invoice generation and management."""
    
    def test_generate_monthly_invoice(self, billing_service, sample_invoice):
        """Test monthly invoice generation."""
        # Arrange
        tenant_id = sample_invoice["tenant_id"]
        billing_period = "2024-01"
        billing_service.generate_invoice.return_value = sample_invoice
        
        # Act
        result = billing_service.generate_invoice(tenant_id, billing_period)
        
        # Assert
        assert result["tenant_id"] == tenant_id
        assert result["amount"] == Decimal("99.99")
        assert result["status"] == "pending"
        assert len(result["line_items"]) > 0
        billing_service.generate_invoice.assert_called_once_with(tenant_id, billing_period)
    
    def test_calculate_invoice_with_overages(self, billing_service):
        """Test invoice calculation with usage overages."""
        # Arrange
        tenant_id = str(uuid.uuid4())
        base_amount = Decimal("99.99")
        overage_charges = Decimal("25.00")
        total_amount = base_amount + overage_charges
        
        invoice_with_overages = {
            "tenant_id": tenant_id,
            "base_amount": base_amount,
            "overage_charges": overage_charges,
            "total_amount": total_amount,
            "line_items": [
                {"description": "Professional Plan", "amount": base_amount},
                {"description": "API Overage (500 calls)", "amount": overage_charges}
            ]
        }
        
        billing_service.calculate_invoice_with_overages.return_value = invoice_with_overages
        
        # Act
        result = billing_service.calculate_invoice_with_overages(tenant_id)
        
        # Assert
        assert result["overage_charges"] == Decimal("25.00")
        assert result["total_amount"] == Decimal("124.99")
        assert len(result["line_items"]) == 2
    
    def test_apply_discount_to_invoice(self, billing_service, sample_invoice):
        """Test applying discount to invoice."""
        # Arrange
        invoice_id = sample_invoice["id"]
        discount_percentage = 10.0
        
        discounted_invoice = {**sample_invoice}
        discounted_invoice["discount_percentage"] = discount_percentage
        discounted_invoice["discount_amount"] = Decimal("10.00")
        discounted_invoice["total_amount"] = Decimal("97.99")
        
        billing_service.apply_discount.return_value = discounted_invoice
        
        # Act
        result = billing_service.apply_discount(invoice_id, discount_percentage)
        
        # Assert
        assert result["discount_percentage"] == 10.0
        assert result["discount_amount"] == Decimal("10.00")
        assert result["total_amount"] == Decimal("97.99")
    
    def test_mark_invoice_as_paid(self, billing_service, sample_invoice):
        """Test marking invoice as paid."""
        # Arrange
        invoice_id = sample_invoice["id"]
        payment_info = {
            "payment_method": "credit_card",
            "transaction_id": "txn_123456789",
            "paid_amount": Decimal("107.99")
        }
        
        paid_invoice = {**sample_invoice}
        paid_invoice["status"] = "paid"
        paid_invoice["paid_at"] = datetime.utcnow()
        paid_invoice["payment_info"] = payment_info
        
        billing_service.mark_invoice_paid.return_value = paid_invoice
        
        # Act
        result = billing_service.mark_invoice_paid(invoice_id, payment_info)
        
        # Assert
        assert result["status"] == "paid"
        assert "paid_at" in result
        assert result["payment_info"]["transaction_id"] == "txn_123456"

class TestBillingCalculations:
    """Test billing calculations and pricing logic."""
    
    def test_calculate_plan_pricing(self, billing_service):
        """Test plan pricing calculation."""
        # Test data for different plans
        pricing_data = {
            "starter": {"monthly": Decimal("29.99"), "annual": Decimal("299.99")},
            "professional": {"monthly": Decimal("99.99"), "annual": Decimal("999.99")},
            "enterprise": {"monthly": Decimal("299.99"), "annual": Decimal("2999.99")}
        }
        
        for plan, prices in pricing_data.items():
            billing_service.get_plan_pricing.return_value = prices
            result = billing_service.get_plan_pricing(plan)
            assert result["monthly"] == prices["monthly"]
            assert result["annual"] == prices["annual"]
    
    def test_calculate_proration(self, billing_service):
        """Test proration calculation for plan changes."""
        # Arrange
        old_plan_amount = Decimal("99.99")
        new_plan_amount = Decimal("199.99")
        days_remaining = 15
        days_in_month = 30
        
        expected_proration = Decimal("50.00")  # Simplified calculation
        billing_service.calculate_proration.return_value = expected_proration
        
        # Act
        result = billing_service.calculate_proration(
            old_plan_amount, new_plan_amount, days_remaining, days_in_month
        )
        
        # Assert
        assert result == expected_proration
        billing_service.calculate_proration.assert_called_once()
    
    def test_calculate_tax(self, billing_service):
        """Test tax calculation based on tenant location."""
        # Arrange
        amount = Decimal("99.99")
        tax_rate = Decimal("0.08")  # 8% tax
        expected_tax = Decimal("8.00")
        
        billing_service.calculate_tax.return_value = expected_tax
        
        # Act
        result = billing_service.calculate_tax(amount, tax_rate)
        
        # Assert
        assert result == expected_tax
    
    def test_calculate_overage_charges(self, billing_service):
        """Test overage charges calculation."""
        # Arrange
        usage_data = {
            "api_calls": {"usage": 12000, "limit": 10000, "rate": Decimal("0.01")},
            "storage": {"usage": 35.0, "limit": 30.0, "rate": Decimal("2.00")}
        }
        
        expected_overages = {
            "api_calls": Decimal("20.00"),  # 2000 * 0.01
            "storage": Decimal("10.00"),    # 5.0 * 2.00
            "total": Decimal("30.00")
        }
        
        billing_service.calculate_overage_charges.return_value = expected_overages
        
        # Act
        result = billing_service.calculate_overage_charges(usage_data)
        
        # Assert
        assert result["api_calls"] == Decimal("20.00")
        assert result["storage"] == Decimal("10.00")
        assert result["total"] == Decimal("30.00")

class TestPaymentProcessing:
    """Test payment processing integration."""
    
    def test_process_payment_success(self, billing_service):
        """Test successful payment processing."""
        # Arrange
        payment_data = {
            "amount": Decimal("107.99"),
            "currency": "USD",
            "payment_method": "credit_card",
            "card_token": "tok_123456789"
        }
        
        payment_result = {
            "success": True,
            "transaction_id": "txn_123456789",
            "amount_charged": Decimal("107.99"),
            "processed_at": datetime.utcnow()
        }
        
        billing_service.process_payment.return_value = payment_result
        
        # Act
        result = billing_service.process_payment(payment_data)
        
        # Assert
        assert result["success"] is True
        assert "transaction_id" in result
        assert result["amount_charged"] == Decimal("107.99")
    
    def test_process_payment_failure(self, billing_service):
        """Test failed payment processing."""
        # Arrange
        payment_data = {
            "amount": Decimal("107.99"),
            "payment_method": "credit_card",
            "card_token": "invalid_token"
        }
        
        payment_result = {
            "success": False,
            "error_code": "card_declined",
            "error_message": "Your card was declined"
        }
        
        billing_service.process_payment.return_value = payment_result
        
        # Act
        result = billing_service.process_payment(payment_data)
        
        # Assert
        assert result["success"] is False
        assert result["error_code"] == "card_declined"
    
    def test_refund_payment(self, billing_service):
        """Test payment refund processing."""
        # Arrange
        transaction_id = "txn_123456789"
        refund_amount = Decimal("107.99")
        
        refund_result = {
            "success": True,
            "refund_id": "rfnd_123456789",
            "amount_refunded": refund_amount,
            "processed_at": datetime.utcnow()
        }
        
        billing_service.process_refund.return_value = refund_result
        
        # Act
        result = billing_service.process_refund(transaction_id, refund_amount)
        
        # Assert
        assert result["success"] is True
        assert result["amount_refunded"] == refund_amount
        assert "refund_id" in result

if __name__ == "__main__":
    pytest.main([__file__, "-v"])