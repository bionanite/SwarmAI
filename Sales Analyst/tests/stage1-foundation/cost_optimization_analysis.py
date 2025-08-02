#!/usr/bin/env python3
"""
Sales Analytics Platform - Cost Optimization Analysis & Recommendations
Analyzes current infrastructure costs and provides specific recommendations to meet <$500/month target
"""

import json
import os
from pathlib import Path

class CostOptimizationAnalyzer:
    def __init__(self):
        self.base_path = Path(__file__).parent.parent.parent
        self.terraform_path = self.base_path / "infrastructure" / "terraform"
        self.dev_config_path = self.terraform_path / "environments" / "dev" / "terraform.tfvars"
        
        # AWS pricing estimates (monthly, us-west-2)
        self.pricing = {
            'vpc': 0,  # VPC itself is free
            'nat_gateway': 45.00,  # $45/month per NAT Gateway
            'nat_gateway_data': 45.00,  # Estimated data processing
            'eip': 3.65,  # Elastic IP when not attached to running instance
            'flow_logs': 10.00,  # VPC Flow Logs storage and processing
            'cloudwatch': 15.00,  # Basic CloudWatch monitoring
            'eks_cluster': 73.00,  # EKS cluster control plane
            'ec2_t3_medium_ondemand': 30.37,  # per instance/month
            'ec2_t3_large_ondemand': 60.74,  # per instance/month
            'ec2_t3_medium_spot': 9.11,  # per instance/month (70% savings)
            'ec2_t3_large_spot': 18.22,  # per instance/month (70% savings)
            'ebs_gp3': 8.00,  # 100GB EBS volume per node
            's3_logs': 2.00,  # Log storage
            'cloudtrail': 2.00,  # CloudTrail events
            'config': 2.00,  # AWS Config rules
        }
    
    def analyze_current_config(self):
        """Analyze current configuration costs"""
        print("Cost Optimization Analysis - Sales Analytics Platform")
        print("="*60)
        
        # Parse current dev configuration
        current_costs = {}
        dev_config = self._parse_dev_config()
        
        # VPC and networking costs
        current_costs['vpc_base'] = 0
        current_costs['nat_gateway'] = self.pricing['nat_gateway'] if dev_config.get('single_nat_gateway', False) else self.pricing['nat_gateway'] * 3
        current_costs['nat_data'] = self.pricing['nat_gateway_data'] if dev_config.get('single_nat_gateway', False) else self.pricing['nat_gateway_data'] * 3
        current_costs['flow_logs'] = self.pricing['flow_logs'] if dev_config.get('enable_flow_logs', True) else 0
        
        # EKS costs
        current_costs['eks_cluster'] = self.pricing['eks_cluster']
        
        # Get EKS node configuration
        eks_config = self._parse_eks_config()
        node_count = eks_config.get('desired_size', 3)
        instance_type = eks_config.get('instance_types', ['t3.medium'])[0]
        capacity_type = eks_config.get('capacity_type', 'ON_DEMAND')
        
        if capacity_type == 'SPOT':
            if 't3.medium' in instance_type:
                current_costs['eks_nodes'] = self.pricing['ec2_t3_medium_spot'] * node_count
            else:
                current_costs['eks_nodes'] = self.pricing['ec2_t3_large_spot'] * node_count
        else:
            if 't3.medium' in instance_type:
                current_costs['eks_nodes'] = self.pricing['ec2_t3_medium_ondemand'] * node_count
            else:
                current_costs['eks_nodes'] = self.pricing['ec2_t3_large_ondemand'] * node_count
        
        current_costs['ebs_storage'] = self.pricing['ebs_gp3'] * node_count
        current_costs['cloudwatch'] = self.pricing['cloudwatch']
        current_costs['s3_logs'] = self.pricing['s3_logs']
        
        # Optional services
        current_costs['cloudtrail'] = self.pricing['cloudtrail'] if dev_config.get('enable_cloudtrail', True) else 0
        current_costs['config'] = self.pricing['config'] if dev_config.get('enable_config', True) else 0
        
        total_current = sum(current_costs.values())
        
        print(f"\nCURRENT MONTHLY COST BREAKDOWN:")
        print("-" * 40)
        for service, cost in current_costs.items():
            if cost > 0:
                print(f"{service.replace('_', ' ').title():<25}: ${cost:>7.2f}")
        print("-" * 40)
        print(f"{'Total Monthly Cost':<25}: ${total_current:>7.2f}")
        print(f"{'Target Cost':<25}: ${500.00:>7.2f}")
        print(f"{'Difference':<25}: ${total_current - 500:>7.2f} ({'OVER' if total_current > 500 else 'UNDER'})")
        
        return current_costs, total_current
    
    def generate_optimization_recommendations(self, current_costs, total_current):
        """Generate specific optimization recommendations"""
        print(f"\n\nCOST OPTIMIZATION RECOMMENDATIONS")
        print("="*60)
        
        optimizations = []
        optimized_costs = current_costs.copy()
        
        # 1. Switch to SPOT instances (biggest savings)
        eks_config = self._parse_eks_config()
        node_count = eks_config.get('desired_size', 3)
        instance_type = eks_config.get('instance_types', ['t3.medium'])[0]
        capacity_type = eks_config.get('capacity_type', 'ON_DEMAND')
        
        if capacity_type == 'ON_DEMAND':
            if 't3.medium' in instance_type:
                savings = (self.pricing['ec2_t3_medium_ondemand'] - self.pricing['ec2_t3_medium_spot']) * node_count
                optimized_costs['eks_nodes'] = self.pricing['ec2_t3_medium_spot'] * node_count
            else:
                savings = (self.pricing['ec2_t3_large_ondemand'] - self.pricing['ec2_t3_large_spot']) * node_count
                optimized_costs['eks_nodes'] = self.pricing['ec2_t3_large_spot'] * node_count
            
            optimizations.append({
                'recommendation': 'Switch EKS nodes to SPOT instances',
                'action': 'Set eks_node_capacity_type = "SPOT" in dev/terraform.tfvars',
                'monthly_savings': savings,
                'implementation': 'Add: eks_node_capacity_type = "SPOT" to dev environment config'
            })
        
        # 2. Reduce EKS node count for dev
        if node_count > 2:
            node_savings = optimized_costs['eks_nodes'] * (node_count - 2) / node_count
            ebs_savings = self.pricing['ebs_gp3'] * (node_count - 2)
            total_node_savings = node_savings + ebs_savings
            
            optimized_costs['eks_nodes'] *= 2 / node_count
            optimized_costs['ebs_storage'] = self.pricing['ebs_gp3'] * 2
            
            optimizations.append({
                'recommendation': 'Reduce EKS node count to 2 for dev environment',
                'action': 'Set eks_node_desired_size = 2, eks_node_min_size = 1 in dev config',
                'monthly_savings': total_node_savings,
                'implementation': 'Add: eks_node_desired_size = 2, eks_node_min_size = 1'
            })
        
        # 3. Use smaller instance types for dev
        if 't3.large' in instance_type:
            if capacity_type == 'SPOT':
                savings = (self.pricing['ec2_t3_large_spot'] - self.pricing['ec2_t3_medium_spot']) * 2
                optimized_costs['eks_nodes'] = self.pricing['ec2_t3_medium_spot'] * 2
            else:
                savings = (self.pricing['ec2_t3_large_ondemand'] - self.pricing['ec2_t3_medium_ondemand']) * 2
                optimized_costs['eks_nodes'] = self.pricing['ec2_t3_medium_ondemand'] * 2
            
            optimizations.append({
                'recommendation': 'Use t3.medium instances for dev environment',
                'action': 'Set eks_node_instance_types = ["t3.medium"] in dev config',
                'monthly_savings': savings,
                'implementation': 'Add: eks_node_instance_types = ["t3.medium"]'
            })
        
        # 4. Implement auto-shutdown for dev environment
        auto_shutdown_savings = optimized_costs['eks_nodes'] * 0.65  # 65% savings for 12 hours/day
        optimized_costs['eks_nodes'] *= 0.35  # Keep 35% for running costs
        
        optimizations.append({
            'recommendation': 'Implement auto-shutdown for dev environment (12 hours/day)',
            'action': 'Use AWS Instance Scheduler or Lambda functions',
            'monthly_savings': auto_shutdown_savings,
            'implementation': 'Create Lambda function to stop/start EKS nodes on schedule'
        })
        
        # 5. Already optimized items (verify configuration)
        dev_config = self._parse_dev_config()
        if not dev_config.get('single_nat_gateway', False):
            optimizations.append({
                'recommendation': 'Ensure single NAT Gateway for dev (already configured)',
                'action': 'Verify single_nat_gateway = true in dev config',
                'monthly_savings': 0,
                'implementation': 'Configuration already optimal'
            })
        
        # Calculate optimized total
        total_optimized = sum(optimized_costs.values())
        total_savings = total_current - total_optimized
        
        print(f"\nOPTIMIZED COST BREAKDOWN:")
        print("-" * 40)
        for service, cost in optimized_costs.items():
            if cost > 0:
                print(f"{service.replace('_', ' ').title():<25}: ${cost:>7.2f}")
        print("-" * 40)
        print(f"{'Optimized Monthly Cost':<25}: ${total_optimized:>7.2f}")
        print(f"{'Target Cost':<25}: ${500.00:>7.2f}")
        print(f"{'Total Monthly Savings':<25}: ${total_savings:>7.2f}")
        print(f"{'Meets Target':<25}: {'✅ YES' if total_optimized <= 500 else '❌ NO'}")
        
        print(f"\n\nDETAILED RECOMMENDATIONS:")
        print("-" * 60)
        for i, opt in enumerate(optimizations, 1):
            print(f"{i}. {opt['recommendation']}")
            print(f"   💰 Monthly Savings: ${opt['monthly_savings']:.2f}")
            print(f"   🔧 Implementation: {opt['implementation']}")
            print(f"   📝 Action: {opt['action']}")
            print()
        
        return optimizations, total_optimized
    
    def _parse_dev_config(self):
        """Parse dev environment configuration"""
        config = {}
        if self.dev_config_path.exists():
            with open(self.dev_config_path, 'r') as f:
                content = f.read()
                
                # Parse key configuration values
                for line in content.split('\n'):
                    line = line.strip()
                    if '=' in line and not line.startswith('#'):
                        key, value = line.split('=', 1)
                        key = key.strip()
                        value = value.strip().strip('"').strip("'")
                        
                        if value.lower() == 'true':
                            config[key] = True
                        elif value.lower() == 'false':
                            config[key] = False
                        elif value.isdigit():
                            config[key] = int(value)
                        else:
                            config[key] = value
        
        return config
    
    def _parse_eks_config(self):
        """Parse EKS configuration from variables and defaults"""
        config = {
            'desired_size': 3,  # Default from variables.tf
            'instance_types': ['t3.medium'],  # Default from variables.tf
            'capacity_type': 'ON_DEMAND'  # Default from variables.tf
        }
        
        # Check if dev environment overrides these values
        dev_config = self._parse_dev_config()
        
        if 'eks_node_desired_size' in dev_config:
            config['desired_size'] = dev_config['eks_node_desired_size']
        if 'eks_node_instance_types' in dev_config:
            config['instance_types'] = [dev_config['eks_node_instance_types']]
        if 'eks_node_capacity_type' in dev_config:
            config['capacity_type'] = dev_config['eks_node_capacity_type']
            
        return config
    
    def generate_optimized_config(self, optimizations):
        """Generate optimized dev environment configuration"""
        print(f"\n\nOPTIMIZED DEV CONFIGURATION")
        print("="*60)
        print("Add the following to infrastructure/terraform/environments/dev/terraform.tfvars:")
        print()
        print("# Cost Optimization Settings")
        print('eks_node_capacity_type = "SPOT"  # 70% cost savings')
        print('eks_node_desired_size = 2        # Reduce node count for dev')
        print('eks_node_min_size = 1           # Allow scaling down to 1')
        print('eks_node_max_size = 3           # Limit max scaling for dev')
        print('eks_node_instance_types = ["t3.medium"]  # Smaller instances for dev')
        print()
        print("# Auto-shutdown configuration (implement via Lambda)")
        print('auto_shutdown_enabled = true     # Enable auto-shutdown')
        print('auto_shutdown_schedule = "0 19 * * MON-FRI"  # Stop at 7 PM')
        print('auto_startup_schedule = "0 7 * * MON-FRI"    # Start at 7 AM')
        print()
        
        # Create the optimized config file
        optimized_config_path = self.terraform_path / "environments" / "dev" / "terraform.tfvars.optimized"
        
        with open(self.dev_config_path, 'r') as f:
            current_content = f.read()
        
        optimized_content = current_content + """

# ============================================================================
# COST OPTIMIZATION SETTINGS - Added by Cost Analysis
# Target: <$500/month for dev environment
# ============================================================================

# EKS Cost Optimizations
eks_node_capacity_type = "SPOT"              # Use SPOT instances (70% savings)
eks_node_desired_size = 2                    # Reduce node count for dev
eks_node_min_size = 1                       # Allow scaling down to 1
eks_node_max_size = 3                       # Limit max scaling for dev
eks_node_instance_types = ["t3.medium"]     # Use smaller instances

# Auto-shutdown Configuration (requires Lambda implementation)
auto_shutdown_enabled = true                 # Enable auto-shutdown
auto_shutdown_schedule = "0 19 * * MON-FRI"  # Stop at 7 PM weekdays
auto_startup_schedule = "0 7 * * MON-FRI"    # Start at 7 AM weekdays

# Additional Cost Controls
max_tenants = 50                             # Further reduce for dev
"""
        
        with open(optimized_config_path, 'w') as f:
            f.write(optimized_content)
        
        print(f"✅ Optimized configuration saved to: {optimized_config_path}")
        return optimized_config_path

def main():
    analyzer = CostOptimizationAnalyzer()
    
    # Analyze current costs
    current_costs, total_current = analyzer.analyze_current_config()
    
    # Generate recommendations
    optimizations, total_optimized = analyzer.generate_optimization_recommendations(current_costs, total_current)
    
    # Generate optimized configuration
    optimized_config_path = analyzer.generate_optimized_config(optimizations)
    
    print(f"\n\nSUMMARY")
    print("="*60)
    print(f"Current Monthly Cost:     ${total_current:.2f}")
    print(f"Optimized Monthly Cost:   ${total_optimized:.2f}")
    print(f"Monthly Savings:          ${total_current - total_optimized:.2f}")
    print(f"Target Achievement:       {'✅ SUCCESS' if total_optimized <= 500 else '❌ NEEDS MORE WORK'}")
    print()
    print("Next Steps:")
    print("1. Review the optimized configuration")
    print("2. Apply the cost optimization settings")
    print("3. Implement auto-shutdown Lambda function")
    print("4. Monitor actual costs after implementation")

if __name__ == "__main__":
    main()