#!/usr/bin/env python3
"""
Sales Analytics Platform - Advanced Stage Completion Monitoring
Provides detailed analysis and automated issue detection after each stage completion
"""

import os
import sys
import json
import subprocess
import datetime
import re
from pathlib import Path
from typing import Dict, List, Tuple, Optional
from dataclasses import dataclass, asdict
from enum import Enum

class Severity(Enum):
    CRITICAL = "🔴 CRITICAL"
    WARNING = "🟡 WARNING"
    INFO = "🔵 INFO"
    SUCCESS = "✅ SUCCESS"

@dataclass
class Issue:
    severity: Severity
    category: str
    description: str
    file_path: Optional[str] = None
    line_number: Optional[int] = None
    fix_suggestion: Optional[str] = None

@dataclass
class StageStatus:
    stage_id: str
    stage_name: str
    completion_percentage: float
    critical_issues: int
    warning_issues: int
    total_tasks: int
    completed_tasks: int
    blocking_issues: List[str]

class StageMonitor:
    def __init__(self, project_root: str):
        self.project_root = Path(project_root)
        self.issues: List[Issue] = []
        self.stage_status: Dict[str, StageStatus] = {}
        
        # Initialize logging
        self.log_dir = self.project_root / "logs"
        self.log_dir.mkdir(exist_ok=True)
        self.log_file = self.log_dir / f"progress_monitor_{datetime.datetime.now().strftime('%Y%m%d_%H%M%S')}.log"
    
    def log(self, message: str, severity: Severity = Severity.INFO):
        """Log message with timestamp and severity"""
        timestamp = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')
        log_entry = f"[{timestamp}] {severity.value}: {message}"
        
        print(log_entry)
        with open(self.log_file, 'a') as f:
            f.write(log_entry + "\n")
    
    def add_issue(self, severity: Severity, category: str, description: str, 
                  file_path: Optional[str] = None, fix_suggestion: Optional[str] = None):
        """Add an issue to the tracking list"""
        issue = Issue(
            severity=severity,
            category=category,
            description=description,
            file_path=file_path,
            fix_suggestion=fix_suggestion
        )
        self.issues.append(issue)
        self.log(f"{category}: {description}", severity)
    
    def check_terraform_infrastructure(self) -> Tuple[int, int]:
        """Check Terraform infrastructure completeness"""
        critical_issues = 0
        warnings = 0
        
        terraform_dir = self.project_root / "infrastructure" / "terraform"
        
        # Required Terraform files
        required_files = {
            "main.tf": "Main Terraform configuration",
            "variables.tf": "Variable definitions",
            "outputs.tf": "Output definitions",
            "vpc.tf": "VPC and networking configuration",
            "security_groups.tf": "Security group definitions",
            "monitoring.tf": "Monitoring and logging"
        }
        
        # Check for required files
        for file, description in required_files.items():
            file_path = terraform_dir / file
            if file_path.exists():
                self.add_issue(Severity.SUCCESS, "Infrastructure", f"{description} found: {file}")
            else:
                self.add_issue(Severity.CRITICAL, "Infrastructure", f"Missing {description}: {file}", 
                             str(file_path), f"Create {file} with {description.lower()}")
                critical_issues += 1
        
        # Check for RDS configuration
        rds_file = terraform_dir / "rds.tf"
        if rds_file.exists():
            self.add_issue(Severity.SUCCESS, "Infrastructure", "RDS database configuration found: rds.tf")
        else:
            self.add_issue(Severity.CRITICAL, "Infrastructure", "Missing RDS database configuration: rds.tf",
                         str(rds_file), "Create rds.tf with PostgreSQL configuration")
            critical_issues += 1
            
        # Check for EKS configuration
        eks_file = terraform_dir / "eks.tf"
        if eks_file.exists():
            self.add_issue(Severity.SUCCESS, "Infrastructure", "EKS Kubernetes cluster configuration found: eks.tf")
        else:
            self.add_issue(Severity.CRITICAL, "Infrastructure", "Missing EKS configuration: eks.tf",
                         str(eks_file), "Create eks.tf with Kubernetes cluster configuration")
            critical_issues += 1
            
        # IAM is integrated in monitoring.tf, not separate file - check content
        monitoring_file = terraform_dir / "monitoring.tf"
        if monitoring_file.exists():
            with open(monitoring_file) as f:
                content = f.read()
            if "aws_iam_role" in content or "aws_iam_policy" in content:
                self.add_issue(Severity.SUCCESS, "Infrastructure", "IAM roles and policies found in monitoring.tf")
            else:
                self.add_issue(Severity.WARNING, "Infrastructure", "IAM configuration may be incomplete in monitoring.tf",
                             str(monitoring_file), "Verify IAM roles and policies are properly configured")
                warnings += 1
        
        return critical_issues, warnings
    
    def check_backend_services(self) -> Tuple[int, int]:
        """Check backend service implementation"""
        critical_issues = 0
        warnings = 0
        
        backend_dir = self.project_root / "backend"
        
        if not backend_dir.exists():
            self.add_issue(Severity.CRITICAL, "Backend", "Backend directory missing",
                         str(backend_dir), "Create backend directory structure")
            return 1, 0
        
        # Required backend structure
        required_structure = {
            "main.py": "Main FastAPI application",
            "core/": "Core application modules",
            "services/": "Business logic services",
            "api/": "API route definitions",
            "models/": "Data models",
            "schemas/": "Pydantic schemas",
            "dependencies/": "Dependency injection"
        }
        
        for item, description in required_structure.items():
            item_path = backend_dir / item
            if item_path.exists():
                self.add_issue(Severity.SUCCESS, "Backend", f"{description} found")
            else:
                self.add_issue(Severity.CRITICAL, "Backend", f"Missing {description}: {item}",
                             str(item_path), f"Create {item} for {description.lower()}")
                critical_issues += 1
        
        # Check specific services
        services_dir = backend_dir / "services"
        if services_dir.exists():
            required_services = ["auth", "tenant", "user", "product", "sales"]
            for service in required_services:
                service_path = services_dir / service
                if service_path.exists():
                    self.add_issue(Severity.SUCCESS, "Backend", f"{service} service found")
                else:
                    self.add_issue(Severity.CRITICAL, "Backend", f"Missing {service} service",
                                 str(service_path), f"Implement {service} service")
                    critical_issues += 1
        
        return critical_issues, warnings
    
    def check_database_setup(self) -> Tuple[int, int]:
        """Check database configuration and schema"""
        critical_issues = 0
        warnings = 0
        
        # Check schema file
        schema_file = self.project_root / "DATABASE_SCHEMA.sql"
        if schema_file.exists():
            self.add_issue(Severity.SUCCESS, "Database", "Database schema file found")
            
            # Analyze schema content
            with open(schema_file) as f:
                content = f.read()
                
            # Check for RLS policies
            if "ROW LEVEL SECURITY" in content.upper():
                self.add_issue(Severity.SUCCESS, "Database", "Row Level Security policies found in schema")
            else:
                self.add_issue(Severity.WARNING, "Database", "No RLS policies found in schema",
                             str(schema_file), "Add Row Level Security policies for multi-tenancy")
                warnings += 1
                
            # Check for tenant_id columns
            if "tenant_id" in content:
                self.add_issue(Severity.SUCCESS, "Database", "Tenant ID columns found in schema")
            else:
                self.add_issue(Severity.CRITICAL, "Database", "No tenant_id columns found",
                             str(schema_file), "Add tenant_id columns for multi-tenant isolation")
                critical_issues += 1
        else:
            self.add_issue(Severity.CRITICAL, "Database", "Database schema file missing",
                         str(schema_file), "Create DATABASE_SCHEMA.sql with complete schema")
            critical_issues += 1
        
        # Check migration system - look for infrastructure/database first, then database
        database_dir = self.project_root / "infrastructure" / "database"
        if not database_dir.exists():
            database_dir = self.project_root / "database"
            
        if database_dir.exists():
            self.add_issue(Severity.SUCCESS, "Database", f"Database management directory found: {database_dir.name}")
            
            # Check for migration system (Flyway or similar)
            flyway_conf = database_dir / "flyway.conf"
            migrations_dir = database_dir / "sql" / "migrations" if (database_dir / "sql").exists() else database_dir / "migrations"
            
            if flyway_conf.exists():
                self.add_issue(Severity.SUCCESS, "Database", "Flyway configuration found")
            
            if migrations_dir.exists():
                migration_files = list(migrations_dir.glob("*.sql"))
                if migration_files:
                    self.add_issue(Severity.SUCCESS, "Database", f"Found {len(migration_files)} migration files")
                else:
                    self.add_issue(Severity.WARNING, "Database", "Migration directory empty",
                                 str(migrations_dir), "Add migration files")
                    warnings += 1
            else:
                self.add_issue(Severity.WARNING, "Database", "Migration directory not found",
                             str(migrations_dir), "Create migration system")
                warnings += 1
        else:
            self.add_issue(Severity.CRITICAL, "Database", "Database directory missing",
                         str(database_dir), "Create database management structure")
            critical_issues += 1
        
        return critical_issues, warnings
    
    def check_frontend_implementation(self) -> Tuple[int, int]:
        """Check frontend implementation status"""
        critical_issues = 0
        warnings = 0
        
        frontend_dir = self.project_root / "sales-analytics-frontend"
        
        if not frontend_dir.exists():
            self.add_issue(Severity.CRITICAL, "Frontend", "Frontend directory missing",
                         str(frontend_dir), "Create Next.js frontend application")
            return 1, 0
        
        # Check package.json
        package_json = frontend_dir / "package.json"
        if package_json.exists():
            with open(package_json) as f:
                package_data = json.load(f)
            
            # Check for required dependencies
            required_deps = [
                "@tanstack/react-query", "zod", "@radix-ui/react-slot", 
                "recharts", "chart.js", "tailwindcss", "typescript"
            ]
            
            dependencies = {**package_data.get("dependencies", {}), **package_data.get("devDependencies", {})}
            
            for dep in required_deps:
                if any(dep in key for key in dependencies.keys()):
                    self.add_issue(Severity.SUCCESS, "Frontend", f"Found dependency: {dep}")
                else:
                    self.add_issue(Severity.WARNING, "Frontend", f"Missing dependency: {dep}",
                                 str(package_json), f"Add {dep} to dependencies")
                    warnings += 1
        else:
            self.add_issue(Severity.CRITICAL, "Frontend", "package.json missing",
                         str(package_json), "Initialize Next.js project")
            critical_issues += 1
        
        # Check for custom implementation
        page_tsx = frontend_dir / "src" / "app" / "page.tsx"
        if page_tsx.exists():
            with open(page_tsx) as f:
                content = f.read()
            
            if "Get started by editing" in content:
                self.add_issue(Severity.WARNING, "Frontend", "Still using default Next.js starter page",
                             str(page_tsx), "Replace with custom Sales Analytics dashboard")
                warnings += 1
            else:
                self.add_issue(Severity.SUCCESS, "Frontend", "Custom page implementation found")
        
        return critical_issues, warnings
    
    def check_cicd_pipeline(self) -> Tuple[int, int]:
        """Check CI/CD pipeline implementation"""
        critical_issues = 0
        warnings = 0
        
        github_dir = self.project_root / ".github"
        workflows_dir = github_dir / "workflows"
        
        if not workflows_dir.exists():
            self.add_issue(Severity.CRITICAL, "CI/CD", "GitHub workflows directory missing",
                         str(workflows_dir), "Create .github/workflows directory")
            return 1, 0
        
        # Required workflow files (flexible naming)
        required_workflows = {
            "infrastructure": "Infrastructure deployment",
            "deploy": "Backend/Frontend application deployment", 
            "ci": "Automated testing",
            "security": "Security scanning",
            "release": "Release management"
        }
        
        workflow_files = list(workflows_dir.glob("*.yml")) + list(workflows_dir.glob("*.yaml"))
        
        if workflow_files:
            self.add_issue(Severity.SUCCESS, "CI/CD", f"Found {len(workflow_files)} workflow files")
            
            for keyword, description in required_workflows.items():
                if any(keyword in wf.name for wf in workflow_files):
                    self.add_issue(Severity.SUCCESS, "CI/CD", f"{description} workflow found")
                else:
                    self.add_issue(Severity.CRITICAL, "CI/CD", f"Missing {description} workflow",
                                 str(workflows_dir / f"{keyword}.yml"), f"Create {keyword}.yml for {description.lower()}")
                    critical_issues += 1
        else:
            self.add_issue(Severity.CRITICAL, "CI/CD", "No workflow files found",
                         str(workflows_dir), "Create GitHub Actions workflows")
            critical_issues += 1
        
        return critical_issues, warnings
    
    def analyze_task_completion(self) -> Dict[str, StageStatus]:
        """Analyze task completion from TASK_IMPLEMENTATION_CHECKLIST.md"""
        checklist_file = self.project_root / "TASK_IMPLEMENTATION_CHECKLIST.md"
        
        if not checklist_file.exists():
            self.add_issue(Severity.CRITICAL, "Documentation", "Task checklist missing",
                         str(checklist_file), "Create task implementation checklist")
            return {}
        
        with open(checklist_file) as f:
            content = f.read()
        
        # Parse stages and tasks
        stages = {}
        current_stage = None
        
        stage_pattern = r'## Stage (\d+): (.+)'
        task_pattern = r'- \[([ x])\] \*\*([\d\.]+)\*\*'
        
        lines = content.split('\n')
        for line in lines:
            stage_match = re.match(stage_pattern, line)
            if stage_match:
                stage_id = f"stage_{stage_match.group(1)}"
                stage_name = stage_match.group(2)
                current_stage = stage_id
                stages[stage_id] = {
                    'name': stage_name,
                    'total_tasks': 0,
                    'completed_tasks': 0,
                    'tasks': []
                }
            
            task_match = re.match(task_pattern, line)
            if task_match and current_stage:
                is_completed = task_match.group(1) == 'x'
                task_id = task_match.group(2)
                
                stages[current_stage]['total_tasks'] += 1
                if is_completed:
                    stages[current_stage]['completed_tasks'] += 1
                
                stages[current_stage]['tasks'].append({
                    'id': task_id,
                    'completed': is_completed
                })
        
        # Convert to StageStatus objects
        stage_status = {}
        for stage_id, data in stages.items():
            completion_percentage = (data['completed_tasks'] / data['total_tasks'] * 100) if data['total_tasks'] > 0 else 0
            
            stage_status[stage_id] = StageStatus(
                stage_id=stage_id,
                stage_name=data['name'],
                completion_percentage=completion_percentage,
                critical_issues=0,  # Will be updated by checks
                warning_issues=0,   # Will be updated by checks
                total_tasks=data['total_tasks'],
                completed_tasks=data['completed_tasks'],
                blocking_issues=[]
            )
        
        return stage_status
    
    def generate_report(self) -> Dict:
        """Generate comprehensive monitoring report"""
        self.log("🔍 Starting comprehensive stage completion analysis...")
        
        # Run all checks
        infra_critical, infra_warnings = self.check_terraform_infrastructure()
        backend_critical, backend_warnings = self.check_backend_services()
        db_critical, db_warnings = self.check_database_setup()
        frontend_critical, frontend_warnings = self.check_frontend_implementation()
        cicd_critical, cicd_warnings = self.check_cicd_pipeline()
        
        # Analyze task completion
        self.stage_status = self.analyze_task_completion()
        
        # Calculate totals
        total_critical = infra_critical + backend_critical + db_critical + frontend_critical + cicd_critical
        total_warnings = infra_warnings + backend_warnings + db_warnings + frontend_warnings + cicd_warnings
        
        # Generate summary
        report = {
            "timestamp": datetime.datetime.now().isoformat(),
            "summary": {
                "total_issues": len(self.issues),
                "critical_issues": total_critical,
                "warning_issues": total_warnings,
                "success_items": len([i for i in self.issues if i.severity == Severity.SUCCESS])
            },
            "stage_status": {k: asdict(v) for k, v in self.stage_status.items()},
            "issues_by_category": self._group_issues_by_category(),
            "recommendations": self._generate_recommendations(),
            "next_steps": self._generate_next_steps()
        }
        
        self._log_summary(report)
        return report
    
    def _group_issues_by_category(self) -> Dict[str, List[Dict]]:
        """Group issues by category"""
        grouped = {}
        for issue in self.issues:
            if issue.category not in grouped:
                grouped[issue.category] = []
            issue_dict = asdict(issue)
            # Convert Severity enum to string for JSON serialization
            issue_dict['severity'] = issue.severity.value
            grouped[issue.category].append(issue_dict)
        return grouped
    
    def _generate_recommendations(self) -> List[str]:
        """Generate recommendations based on findings"""
        recommendations = []
        
        critical_count = len([i for i in self.issues if i.severity == Severity.CRITICAL])
        
        if critical_count > 10:
            recommendations.append("URGENT: Multiple critical issues found. Focus on Stage 1 completion before proceeding.")
        elif critical_count > 5:
            recommendations.append("HIGH PRIORITY: Several critical issues need immediate attention.")
        elif critical_count > 0:
            recommendations.append("Address critical issues before moving to next stage.")
        else:
            recommendations.append("✅ No critical issues found. Ready for next stage development.")
        
        # Category-specific recommendations
        categories = self._group_issues_by_category()
        
        if "Infrastructure" in categories:
            infra_critical = len([i for i in categories["Infrastructure"] if i["severity"] == "🔴 CRITICAL"])
            if infra_critical > 0:
                recommendations.append("Complete EKS and RDS infrastructure before backend development.")
        
        if "Backend" in categories:
            backend_critical = len([i for i in categories["Backend"] if i["severity"] == "🔴 CRITICAL"])
            if backend_critical > 0:
                recommendations.append("Implement FastAPI backend structure as foundation for all services.")
        
        return recommendations
    
    def _generate_next_steps(self) -> List[str]:
        """Generate specific next steps"""
        next_steps = []
        
        # Priority order based on dependencies
        if any(i.category == "Infrastructure" and i.severity == Severity.CRITICAL for i in self.issues):
            next_steps.append("1. Complete infrastructure setup (EKS, RDS) - BLOCKS all development")
        
        if any(i.category == "Database" and i.severity == Severity.CRITICAL for i in self.issues):
            next_steps.append("2. Deploy database schema and RLS policies - REQUIRED for backend")
        
        if any(i.category == "Backend" and i.severity == Severity.CRITICAL for i in self.issues):
            next_steps.append("3. Implement FastAPI backend structure - REQUIRED for frontend integration")
        
        if any(i.category == "CI/CD" and i.severity == Severity.CRITICAL for i in self.issues):
            next_steps.append("4. Setup GitHub Actions workflows - REQUIRED for deployments")
        
        if any(i.category == "Frontend" and i.severity == Severity.WARNING for i in self.issues):
            next_steps.append("5. Complete frontend dashboard implementation")
        
        return next_steps
    
    def _log_summary(self, report: Dict):
        """Log summary of findings"""
        self.log("=" * 50)
        self.log("📊 MONITORING SUMMARY REPORT")
        self.log("=" * 50)
        
        summary = report["summary"]
        self.log(f"Total Issues Found: {summary['total_issues']}")
        self.log(f"Critical Issues: {summary['critical_issues']}")
        self.log(f"Warning Issues: {summary['warning_issues']}")
        self.log(f"Success Items: {summary['success_items']}")
        
        self.log("\n🎯 TOP RECOMMENDATIONS:")
        for i, rec in enumerate(report["recommendations"][:3], 1):
            self.log(f"{i}. {rec}")
        
        self.log("\n📋 IMMEDIATE NEXT STEPS:")
        for step in report["next_steps"][:3]:
            self.log(step)
        
        # Overall assessment
        critical_count = summary['critical_issues']
        if critical_count == 0:
            self.log("✅ OVERALL STATUS: Ready for next stage", Severity.SUCCESS)
        elif critical_count <= 3:
            self.log("⚠️  OVERALL STATUS: Minor issues, proceed with caution", Severity.WARNING)
        else:
            self.log("❌ OVERALL STATUS: Multiple blockers, immediate action required", Severity.CRITICAL)
    
    def save_report(self, report: Dict, filename: str = None):
        """Save report to JSON file"""
        if not filename:
            filename = f"progress_report_{datetime.datetime.now().strftime('%Y%m%d_%H%M%S')}.json"
        
        report_file = self.log_dir / filename
        with open(report_file, 'w') as f:
            json.dump(report, f, indent=2)
        
        self.log(f"📄 Report saved to: {report_file}")
        return report_file

def main():
    """Main execution function"""
    project_root = Path(__file__).parent.parent
    monitor = StageMonitor(str(project_root))
    
    try:
        # Generate comprehensive report
        report = monitor.generate_report()
        
        # Save report
        report_file = monitor.save_report(report)
        
        # Exit with appropriate code
        critical_issues = report["summary"]["critical_issues"]
        sys.exit(1 if critical_issues > 0 else 0)
        
    except Exception as e:
        monitor.log(f"Error during monitoring: {str(e)}", Severity.CRITICAL)
        sys.exit(1)

if __name__ == "__main__":
    main()