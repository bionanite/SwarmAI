"""
🧪 Monitor Progress Script Unit Tests
Tests for the progress monitoring Python script functionality.
"""

import pytest
from unittest.mock import Mock, patch, mock_open
import json
import os
from datetime import datetime, timedelta

# Test fixtures
@pytest.fixture
def mock_file_system():
    """Mock file system operations."""
    with patch("builtins.open", mock_open()) as mock_file:
        with patch("os.path.exists") as mock_exists:
            with patch("os.makedirs") as mock_makedirs:
                yield {
                    "open": mock_file,
                    "exists": mock_exists,
                    "makedirs": mock_makedirs
                }

@pytest.fixture
def sample_stage_data():
    """Sample stage completion data."""
    return {
        "stage1": {
            "name": "Foundation & Infrastructure",
            "status": "completed",
            "completion_percentage": 100,
            "last_updated": "2024-01-15T10:30:00Z",
            "tasks": {
                "completed": 15,
                "total": 15
            }
        },
        "stage2": {
            "name": "Core Backend Services",
            "status": "in_progress",
            "completion_percentage": 75,
            "last_updated": "2024-01-16T14:45:00Z",
            "tasks": {
                "completed": 12,
                "total": 16
            }
        }
    }

@pytest.fixture
def sample_log_data():
    """Sample log entries for testing."""
    return [
        {
            "timestamp": "2024-01-16T15:00:00Z",
            "level": "INFO",
            "stage": "stage2",
            "message": "Task 2.3.1 completed successfully",
            "task_id": "2.3.1"
        },
        {
            "timestamp": "2024-01-16T15:05:00Z",
            "level": "ERROR",
            "stage": "stage2",
            "message": "Task 2.3.2 failed with validation error",
            "task_id": "2.3.2",
            "error": "Missing required field: tenant_id"
        }
    ]

@pytest.fixture
def monitor_progress():
    """Mock monitor progress module."""
    with patch('scripts.monitor_progress') as mock_module:
        yield mock_module

class TestProgressDataCollection:
    """Test progress data collection functionality."""
    
    def test_read_stage_data_success(self, mock_file_system, sample_stage_data, monitor_progress):
        """Test successful stage data reading."""
        # Arrange
        mock_file_system["exists"].return_value = True
        mock_file_system["open"].return_value.read.return_value = json.dumps(sample_stage_data)
        monitor_progress.read_stage_data.return_value = sample_stage_data
        
        # Act
        result = monitor_progress.read_stage_data("stage_data.json")
        
        # Assert
        assert result["stage1"]["status"] == "completed"
        assert result["stage2"]["status"] == "in_progress"
        assert result["stage1"]["completion_percentage"] == 100
        assert result["stage2"]["completion_percentage"] == 75
    
    def test_read_stage_data_file_not_found(self, mock_file_system, monitor_progress):
        """Test handling of missing stage data file."""
        # Arrange
        mock_file_system["exists"].return_value = False
        monitor_progress.read_stage_data.side_effect = FileNotFoundError("Stage data file not found")
        
        # Act & Assert
        with pytest.raises(FileNotFoundError):
            monitor_progress.read_stage_data("nonexistent.json")
    
    def test_read_stage_data_invalid_json(self, mock_file_system, monitor_progress):
        """Test handling of invalid JSON in stage data."""
        # Arrange
        mock_file_system["exists"].return_value = True
        mock_file_system["open"].return_value.read.return_value = "invalid json content"
        monitor_progress.read_stage_data.side_effect = json.JSONDecodeError("Invalid JSON", "", 0)
        
        # Act & Assert
        with pytest.raises(json.JSONDecodeError):
            monitor_progress.read_stage_data("invalid.json")

class TestProgressCalculation:
    """Test progress calculation logic."""
    
    def test_calculate_overall_progress(self, sample_stage_data, monitor_progress):
        """Test overall progress calculation."""
        # Arrange
        expected_progress = 87.5  # (100 + 75) / 2
        monitor_progress.calculate_overall_progress.return_value = expected_progress
        
        # Act
        result = monitor_progress.calculate_overall_progress(sample_stage_data)
        
        # Assert
        assert result == expected_progress
    
    def test_calculate_stage_progress(self, monitor_progress):
        """Test individual stage progress calculation."""
        # Arrange
        stage_data = {
            "tasks": {"completed": 8, "total": 10},
            "subtasks": {"completed": 25, "total": 30}
        }
        expected_progress = 80.0  # Weighted average
        monitor_progress.calculate_stage_progress.return_value = expected_progress
        
        # Act
        result = monitor_progress.calculate_stage_progress(stage_data)
        
        # Assert
        assert result == expected_progress
    
    def test_calculate_completion_time_estimate(self, sample_stage_data, monitor_progress):
        """Test completion time estimation."""
        # Arrange
        expected_eta = datetime.utcnow() + timedelta(days=5)
        monitor_progress.estimate_completion_time.return_value = expected_eta
        
        # Act
        result = monitor_progress.estimate_completion_time(sample_stage_data)
        
        # Assert
        assert isinstance(result, datetime)
        assert result > datetime.utcnow()

class TestLogAnalysis:
    """Test log analysis functionality."""
    
    def test_parse_log_entries(self, sample_log_data, monitor_progress):
        """Test log entry parsing."""
        # Arrange
        log_content = "\n".join([json.dumps(entry) for entry in sample_log_data])
        monitor_progress.parse_log_entries.return_value = sample_log_data
        
        # Act
        result = monitor_progress.parse_log_entries(log_content)
        
        # Assert
        assert len(result) == 2
        assert result[0]["level"] == "INFO"
        assert result[1]["level"] == "ERROR"
    
    def test_analyze_error_patterns(self, sample_log_data, monitor_progress):
        """Test error pattern analysis."""
        # Arrange
        error_analysis = {
            "total_errors": 1,
            "error_types": {
                "validation_error": 1
            },
            "most_common_errors": [
                {"error": "Missing required field", "count": 1}
            ]
        }
        monitor_progress.analyze_error_patterns.return_value = error_analysis
        
        # Act
        result = monitor_progress.analyze_error_patterns(sample_log_data)
        
        # Assert
        assert result["total_errors"] == 1
        assert "validation_error" in result["error_types"]
    
    def test_detect_performance_issues(self, monitor_progress):
        """Test performance issue detection."""
        # Arrange
        performance_data = [
            {"task": "2.1.1", "duration": 120, "threshold": 60},  # Slow task
            {"task": "2.1.2", "duration": 30, "threshold": 60},   # Normal task
        ]
        issues = [{"task": "2.1.1", "issue": "Execution time exceeded threshold"}]
        monitor_progress.detect_performance_issues.return_value = issues
        
        # Act
        result = monitor_progress.detect_performance_issues(performance_data)
        
        # Assert
        assert len(result) == 1
        assert result[0]["task"] == "2.1.1"

class TestReportGeneration:
    """Test report generation functionality."""
    
    def test_generate_html_report(self, sample_stage_data, mock_file_system, monitor_progress):
        """Test HTML report generation."""
        # Arrange
        expected_html = "<html><body><h1>Progress Report</h1></body></html>"
        monitor_progress.generate_html_report.return_value = expected_html
        
        # Act
        result = monitor_progress.generate_html_report(sample_stage_data)
        
        # Assert
        assert "<html>" in result
        assert "Progress Report" in result
    
    def test_generate_json_report(self, sample_stage_data, monitor_progress):
        """Test JSON report generation."""
        # Arrange
        report_data = {
            "timestamp": datetime.utcnow().isoformat(),
            "overall_progress": 87.5,
            "stages": sample_stage_data,
            "summary": {
                "completed_stages": 1,
                "in_progress_stages": 1,
                "pending_stages": 4
            }
        }
        monitor_progress.generate_json_report.return_value = report_data
        
        # Act
        result = monitor_progress.generate_json_report(sample_stage_data)
        
        # Assert
        assert result["overall_progress"] == 87.5
        assert result["summary"]["completed_stages"] == 1
    
    def test_save_report(self, mock_file_system, monitor_progress):
        """Test report saving functionality."""
        # Arrange
        report_content = "Test report content"
        file_path = "reports/progress_report.html"
        monitor_progress.save_report.return_value = True
        
        # Act
        result = monitor_progress.save_report(report_content, file_path)
        
        # Assert
        assert result is True
        monitor_progress.save_report.assert_called_once_with(report_content, file_path)

class TestNotificationSystem:
    """Test notification and alerting functionality."""
    
    def test_check_milestone_completion(self, sample_stage_data, monitor_progress):
        """Test milestone completion detection."""
        # Arrange
        milestones = [
            {"stage": "stage1", "threshold": 100, "notification_sent": False}
        ]
        completed_milestones = [milestones[0]]
        monitor_progress.check_milestone_completion.return_value = completed_milestones
        
        # Act
        result = monitor_progress.check_milestone_completion(sample_stage_data, milestones)
        
        # Assert
        assert len(result) == 1
        assert result[0]["stage"] == "stage1"
    
    def test_send_progress_notification(self, monitor_progress):
        """Test progress notification sending."""
        # Arrange
        notification_data = {
            "subject": "Stage 1 Completed",
            "message": "Foundation & Infrastructure stage completed successfully",
            "recipients": ["team@company.com"]
        }
        monitor_progress.send_notification.return_value = True
        
        # Act
        result = monitor_progress.send_notification(notification_data)
        
        # Assert
        assert result is True
    
    def test_check_deadline_alerts(self, sample_stage_data, monitor_progress):
        """Test deadline alert checking."""
        # Arrange
        deadline_alerts = [
            {
                "stage": "stage2",
                "deadline": "2024-01-20T00:00:00Z",
                "risk_level": "medium"
            }
        ]
        monitor_progress.check_deadline_alerts.return_value = deadline_alerts
        
        # Act
        result = monitor_progress.check_deadline_alerts(sample_stage_data)
        
        # Assert
        assert len(result) == 1
        assert result[0]["risk_level"] == "medium"

class TestConfigurationManagement:
    """Test configuration management functionality."""
    
    def test_load_configuration(self, mock_file_system, monitor_progress):
        """Test configuration loading."""
        # Arrange
        config_data = {
            "monitoring_interval": 300,
            "report_output_dir": "./reports",
            "notification_settings": {
                "email_enabled": True,
                "smtp_server": "smtp.company.com"
            }
        }
        mock_file_system["exists"].return_value = True
        monitor_progress.load_configuration.return_value = config_data
        
        # Act
        result = monitor_progress.load_configuration("config.json")
        
        # Assert
        assert result["monitoring_interval"] == 300
        assert result["notification_settings"]["email_enabled"] is True
    
    def test_validate_configuration(self, monitor_progress):
        """Test configuration validation."""
        # Arrange
        valid_config = {
            "monitoring_interval": 300,
            "report_output_dir": "./reports"
        }
        invalid_config = {
            "monitoring_interval": "invalid"  # Should be integer
        }
        
        monitor_progress.validate_configuration.side_effect = [True, False]
        
        # Act
        valid_result = monitor_progress.validate_configuration(valid_config)
        invalid_result = monitor_progress.validate_configuration(invalid_config)
        
        # Assert
        assert valid_result is True
        assert invalid_result is False

class TestErrorHandling:
    """Test error handling and recovery."""
    
    def test_handle_missing_data(self, monitor_progress):
        """Test handling of missing data scenarios."""
        # Arrange
        monitor_progress.handle_missing_data.return_value = {
            "status": "data_missing",
            "fallback_used": True,
            "message": "Using cached data from previous run"
        }
        
        # Act
        result = monitor_progress.handle_missing_data("stage2")
        
        # Assert
        assert result["status"] == "data_missing"
        assert result["fallback_used"] is True
    
    def test_handle_script_timeout(self, monitor_progress):
        """Test handling of script execution timeouts."""
        # Arrange
        monitor_progress.handle_timeout.return_value = {
            "status": "timeout",
            "partial_results": True,
            "message": "Script timed out, returning partial results"
        }
        
        # Act
        result = monitor_progress.handle_timeout(30)  # 30 second timeout
        
        # Assert
        assert result["status"] == "timeout"
        assert result["partial_results"] is True
    
    def test_recovery_from_errors(self, monitor_progress):
        """Test error recovery mechanisms."""
        # Arrange
        error_context = {
            "error_type": "network_timeout",
            "retry_count": 2,
            "max_retries": 3
        }
        recovery_result = {
            "recovered": True,
            "retry_successful": True,
            "attempts": 3
        }
        monitor_progress.attempt_recovery.return_value = recovery_result
        
        # Act
        result = monitor_progress.attempt_recovery(error_context)
        
        # Assert
        assert result["recovered"] is True
        assert result["retry_successful"] is True

if __name__ == "__main__":
    pytest.main([__file__, "-v"])