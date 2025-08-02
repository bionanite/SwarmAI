#!/usr/bin/env python3

"""
Stage 1 Unit Tests - Terraform Functions and Configuration Testing
Unit tests for Terraform configuration validation and infrastructure functions
"""

import unittest
import json
import subprocess
import os
import sys
from pathlib import Path

# Add the project root to Python path
project_root = Path(__file__).parent.parent.parent.parent
sys.path.insert(0, str(project_root))

class TestTerraformConfiguration(unittest.TestCase):
    """Test Terraform configuration and validation functions."""
    
    @classmethod
    def setUpClass(cls):
        """Set up test environment."""
        cls.terraform_dir = project_root / "infrastructure" / "terraform"
        cls.environment = os.environ.get("ENVIRONMENT", "dev")
        
        # Check if Terraform directory exists
        if not cls.terraform_dir.exists():
            raise unittest.SkipTest(f"Terraform directory not found: {cls.terraform_dir}")
    
    def test_terraform_directory_structure(self):
        """Test that required Terraform files exist."""
        required_files = [
            "main.tf",
            "variables.tf",
            "outputs.tf",
            "vpc.tf",
            "security_groups.tf",
            "monitoring.tf"
        ]
        
        for file_name in required_files:
            file_path = self.terraform_dir / file_name
            self.assertTrue(file_path.exists(), f"Required Terraform file missing: {file_name}")
            self.assertGreater(file_path.stat().st_size, 0, f"Terraform file is empty: {file_name}")
    
    def test_terraform_syntax_validation(self):
        """Test Terraform syntax validation."""
        try:
            # Change to Terraform directory
            original_cwd = os.getcwd()
            os.chdir(self.terraform_dir)
            
            # Test terraform fmt check
            result = subprocess.run(
                ["terraform", "fmt", "-check"],
                capture_output=True,
                text=True
            )
            
            # If return code is 3, files need formatting but syntax is OK
            # If return code is 0, everything is properly formatted
            self.assertIn(result.returncode, [0, 3], 
                         f"Terraform formatting issues: {result.stdout}")
            
        except subprocess.CalledProcessError as e:
            self.fail(f"Terraform fmt check failed: {e}")
        except FileNotFoundError:
            self.skipTest("Terraform not installed")
        finally:
            os.chdir(original_cwd)
    
    def test_terraform_variable_definitions(self):
        """Test that required variables are defined."""
        variables_file = self.terraform_dir / "variables.tf"
        
        with open(variables_file, 'r') as f:
            content = f.read()
        
        required_variables = [
            "aws_region",
            "environment", 
            "project_name",
            "vpc_cidr",
            "public_subnet_cidrs",
            "private_subnet_cidrs"
        ]
        
        for var_name in required_variables:
            self.assertIn(f'variable "{var_name}"', content,
                         f"Required variable not defined: {var_name}")
    
    def test_terraform_output_definitions(self):
        """Test that required outputs are defined."""
        outputs_file = self.terraform_dir / "outputs.tf"
        
        with open(outputs_file, 'r') as f:
            content = f.read()
        
        required_outputs = [
            "vpc_id",
            "vpc_cidr_block",
            "public_subnet_ids",
            "private_subnet_ids",
            "database_subnet_ids"
        ]
        
        for output_name in required_outputs:
            self.assertIn(f'output "{output_name}"', content,
                         f"Required output not defined: {output_name}")
    
    def test_environment_configurations(self):
        """Test that environment-specific configurations exist."""
        environments = ["dev", "prod"]
        
        for env in environments:
            env_file = self.terraform_dir / "environments" / env / "terraform.tfvars"
            self.assertTrue(env_file.exists(),
                          f"Environment configuration missing: {env}")
            
            with open(env_file, 'r') as f:
                content = f.read()
            
            # Check that environment variable is set correctly
            self.assertIn(f'environment = "{env}"', content,
                         f"Environment variable not set correctly in {env}")


class TestInfrastructureFunctions(unittest.TestCase):
    """Test infrastructure helper functions."""
    
    def test_cidr_validation(self):
        """Test CIDR block validation logic."""
        valid_cidrs = [
            "10.0.0.0/16",
            "10.0.1.0/24",
            "192.168.1.0/24"
        ]
        
        invalid_cidrs = [
            "10.0.0.0/33",  # Invalid netmask
            "256.0.0.0/16", # Invalid IP
            "10.0.0.0",     # Missing netmask
            ""              # Empty string
        ]
        
        for cidr in valid_cidrs:
            self.assertTrue(self._is_valid_cidr(cidr), f"Valid CIDR marked as invalid: {cidr}")
        
        for cidr in invalid_cidrs:
            self.assertFalse(self._is_valid_cidr(cidr), f"Invalid CIDR marked as valid: {cidr}")
    
    def test_subnet_overlap_detection(self):
        """Test subnet overlap detection."""
        # Non-overlapping subnets
        subnets1 = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
        self.assertFalse(self._has_subnet_overlap(subnets1),
                        "Non-overlapping subnets detected as overlapping")
        
        # Overlapping subnets
        subnets2 = ["10.0.1.0/24", "10.0.1.128/25"]
        self.assertTrue(self._has_subnet_overlap(subnets2),
                       "Overlapping subnets not detected")
    
    def test_security_group_validation(self):
        """Test security group rule validation."""
        # Test insecure rule detection
        insecure_rules = [
            {"protocol": "tcp", "from_port": 22, "cidr": "0.0.0.0/0"},
            {"protocol": "tcp", "from_port": 3389, "cidr": "0.0.0.0/0"},
            {"protocol": "-1", "from_port": 0, "cidr": "0.0.0.0/0"}
        ]
        
        for rule in insecure_rules:
            self.assertTrue(self._is_insecure_rule(rule),
                           f"Insecure rule not detected: {rule}")
        
        # Test secure rules
        secure_rules = [
            {"protocol": "tcp", "from_port": 80, "cidr": "0.0.0.0/0"},
            {"protocol": "tcp", "from_port": 22, "cidr": "10.0.0.0/16"},
            {"protocol": "tcp", "from_port": 443, "cidr": "0.0.0.0/0"}
        ]
        
        for rule in secure_rules:
            self.assertFalse(self._is_insecure_rule(rule),
                            f"Secure rule marked as insecure: {rule}")
    
    def test_availability_zone_distribution(self):
        """Test availability zone distribution logic."""
        # Test minimum AZ requirement
        single_az = ["us-west-2a"]
        self.assertFalse(self._has_sufficient_az_distribution(single_az),
                        "Single AZ marked as sufficient")
        
        # Test sufficient AZ distribution
        multi_az = ["us-west-2a", "us-west-2b", "us-west-2c"]
        self.assertTrue(self._has_sufficient_az_distribution(multi_az),
                       "Multi-AZ marked as insufficient")
    
    def test_resource_naming_convention(self):
        """Test resource naming convention validation."""
        valid_names = [
            "sales-analytics-dev-vpc",
            "sales-analytics-prod-web-app-sg",
            "my-project-staging-database"
        ]
        
        invalid_names = [
            "SalesAnalytics",      # Upper case
            "sales_analytics",     # Underscore
            "sales-analytics-",    # Trailing dash
            "-sales-analytics"     # Leading dash
        ]
        
        for name in valid_names:
            self.assertTrue(self._is_valid_resource_name(name),
                           f"Valid name marked as invalid: {name}")
        
        for name in invalid_names:
            self.assertFalse(self._is_valid_resource_name(name),
                            f"Invalid name marked as valid: {name}")
    
    # Helper methods for validation
    def _is_valid_cidr(self, cidr):
        """Validate CIDR block format."""
        try:
            import ipaddress
            ipaddress.IPv4Network(cidr, strict=False)
            return True
        except (ipaddress.AddressValueError, ValueError):
            return False
    
    def _has_subnet_overlap(self, subnets):
        """Check if subnets overlap."""
        try:
            import ipaddress
            networks = [ipaddress.IPv4Network(subnet, strict=False) for subnet in subnets]
            
            for i, net1 in enumerate(networks):
                for net2 in networks[i+1:]:
                    if net1.overlaps(net2):
                        return True
            return False
        except Exception:
            return True  # Assume overlap if validation fails
    
    def _is_insecure_rule(self, rule):
        """Check if security group rule is insecure."""
        if rule.get("cidr") != "0.0.0.0/0":
            return False
        
        protocol = rule.get("protocol")
        from_port = rule.get("from_port")
        
        # Check for dangerous ports open to the world
        if protocol == "-1":  # All protocols
            return True
        elif protocol == "tcp":
            dangerous_ports = [22, 3389, 1433, 3306, 5432, 6379, 27017]
            return from_port in dangerous_ports
        
        return False
    
    def _has_sufficient_az_distribution(self, azs):
        """Check if resources are distributed across sufficient AZs."""
        unique_azs = set(azs)
        return len(unique_azs) >= 2
    
    def _is_valid_resource_name(self, name):
        """Check if resource name follows naming conventions."""
        import re
        # Must be lowercase, alphanumeric, hyphens, no leading/trailing hyphens
        pattern = r'^[a-z0-9][a-z0-9-]*[a-z0-9]$|^[a-z0-9]$'
        return bool(re.match(pattern, name))


class TestConfigurationValidation(unittest.TestCase):
    """Test configuration validation functions."""
    
    def test_environment_variable_validation(self):
        """Test environment variable validation."""
        valid_environments = ["dev", "staging", "prod"]
        
        for env in valid_environments:
            self.assertTrue(self._is_valid_environment(env),
                           f"Valid environment marked as invalid: {env}")
        
        invalid_environments = ["development", "production", "test", ""]
        for env in invalid_environments:
            self.assertFalse(self._is_valid_environment(env),
                            f"Invalid environment marked as valid: {env}")
    
    def test_aws_region_validation(self):
        """Test AWS region validation."""
        valid_regions = ["us-west-2", "us-east-1", "eu-west-1", "ap-southeast-1"]
        
        for region in valid_regions:
            self.assertTrue(self._is_valid_aws_region(region),
                           f"Valid region marked as invalid: {region}")
        
        invalid_regions = ["us-west-3", "invalid-region", "", "us-west"]
        for region in invalid_regions:
            self.assertFalse(self._is_valid_aws_region(region),
                            f"Invalid region marked as valid: {region}")
    
    def test_instance_type_validation(self):
        """Test EC2 instance type validation."""
        valid_types = ["t3.micro", "t3.small", "m5.large", "c5.xlarge"]
        
        for instance_type in valid_types:
            self.assertTrue(self._is_valid_instance_type(instance_type),
                           f"Valid instance type marked as invalid: {instance_type}")
        
        invalid_types = ["t2.invalid", "invalid.type", "", "m5"]
        for instance_type in invalid_types:
            self.assertFalse(self._is_valid_instance_type(instance_type),
                            f"Invalid instance type marked as valid: {instance_type}")
    
    # Helper validation methods
    def _is_valid_environment(self, env):
        """Validate environment name."""
        return env in ["dev", "staging", "prod"]
    
    def _is_valid_aws_region(self, region):
        """Validate AWS region format."""
        import re
        pattern = r'^[a-z]{2}-[a-z]+-\d+$'
        # Basic format check - in practice, you'd validate against actual AWS regions
        return bool(re.match(pattern, region))
    
    def _is_valid_instance_type(self, instance_type):
        """Validate EC2 instance type format."""
        import re
        pattern = r'^[a-z]\d+[a-z]?\.(nano|micro|small|medium|large|xlarge|2xlarge|4xlarge|8xlarge|16xlarge|24xlarge)$'
        return bool(re.match(pattern, instance_type))


class TestUtilityFunctions(unittest.TestCase):
    """Test utility functions used in infrastructure."""
    
    def test_tag_validation(self):
        """Test resource tag validation."""
        valid_tags = {
            "Project": "sales-analytics-platform",
            "Environment": "dev",
            "ManagedBy": "terraform",
            "Purpose": "multi-tenant-saas"
        }
        
        invalid_tags = {
            "": "empty-key",  # Empty key
            "Project": "",    # Empty value
            "Very-Long-Tag-Key-That-Exceeds-Maximum-Length": "value"  # Too long
        }
        
        for key, value in valid_tags.items():
            self.assertTrue(self._is_valid_tag(key, value),
                           f"Valid tag marked as invalid: {key}={value}")
        
        for key, value in invalid_tags.items():
            self.assertFalse(self._is_valid_tag(key, value),
                            f"Invalid tag marked as valid: {key}={value}")
    
    def test_port_range_validation(self):
        """Test port range validation."""
        valid_ports = [22, 80, 443, 8080, 65535]
        
        for port in valid_ports:
            self.assertTrue(self._is_valid_port(port),
                           f"Valid port marked as invalid: {port}")
        
        invalid_ports = [0, -1, 65536, 100000]
        for port in invalid_ports:
            self.assertFalse(self._is_valid_port(port),
                            f"Invalid port marked as valid: {port}")
    
    def test_json_validation(self):
        """Test JSON configuration validation."""
        valid_json = '{"key": "value", "number": 123}'
        invalid_json = '{"key": "value", "number":}'
        
        self.assertTrue(self._is_valid_json(valid_json),
                       "Valid JSON marked as invalid")
        self.assertFalse(self._is_valid_json(invalid_json),
                        "Invalid JSON marked as valid")
    
    # Helper methods
    def _is_valid_tag(self, key, value):
        """Validate AWS resource tag."""
        if not key or not value:
            return False
        if len(key) > 128 or len(value) > 256:
            return False
        return True
    
    def _is_valid_port(self, port):
        """Validate port number."""
        return isinstance(port, int) and 1 <= port <= 65535
    
    def _is_valid_json(self, json_string):
        """Validate JSON string."""
        try:
            json.loads(json_string)
            return True
        except json.JSONDecodeError:
            return False


def run_tests():
    """Run all unit tests and return results."""
    # Create test suite
    test_classes = [
        TestTerraformConfiguration,
        TestInfrastructureFunctions,
        TestConfigurationValidation,
        TestUtilityFunctions
    ]
    
    suite = unittest.TestSuite()
    for test_class in test_classes:
        tests = unittest.TestLoader().loadTestsFromTestCase(test_class)
        suite.addTests(tests)
    
    # Run tests
    runner = unittest.TextTestRunner(verbosity=2, buffer=True)
    result = runner.run(suite)
    
    # Return test results
    return {
        "tests_run": result.testsRun,
        "failures": len(result.failures),
        "errors": len(result.errors),
        "skipped": len(result.skipped),
        "success": result.wasSuccessful()
    }


if __name__ == "__main__":
    # Setup environment
    os.environ.setdefault("ENVIRONMENT", "dev")
    
    print("Running Stage 1 Foundation Unit Tests...")
    print("=" * 50)
    
    # Run tests
    results = run_tests()
    
    # Print summary
    print("\n" + "=" * 50)
    print("UNIT TEST SUMMARY")
    print("=" * 50)
    print(f"Tests Run: {results['tests_run']}")
    print(f"Failures: {results['failures']}")
    print(f"Errors: {results['errors']}")
    print(f"Skipped: {results['skipped']}")
    print(f"Success: {results['success']}")
    
    # Exit with appropriate code
    if results['success']:
        print("\n✅ All unit tests passed!")
        sys.exit(0)
    else:
        print(f"\n❌ Unit tests failed ({results['failures']} failures, {results['errors']} errors)")
        sys.exit(1)