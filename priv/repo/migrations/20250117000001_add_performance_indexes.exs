defmodule SwarmAI.Repo.Migrations.AddPerformanceIndexes do
  use Ecto.Migration

  def up do
    # Indexes for jobs table
    create_if_not_exists index(:jobs, [:state])
    create_if_not_exists index(:jobs, [:created_at])
    create_if_not_exists index(:jobs, [:updated_at])
    create_if_not_exists index(:jobs, [:state, :created_at])
    create_if_not_exists index(:jobs, [:agent_name])
    create_if_not_exists index(:jobs, [:status, :priority], name: :jobs_status_priority_index)
    
    # Indexes for job_steps table
    create_if_not_exists index(:job_steps, [:job_id])
    create_if_not_exists index(:job_steps, [:state])
    create_if_not_exists index(:job_steps, [:created_at])
    create_if_not_exists index(:job_steps, [:job_id, :state])
    create_if_not_exists index(:job_steps, [:gene_name])
    
    # Indexes for oban_jobs table (background jobs)
    create_if_not_exists index(:oban_jobs, [:queue, :state, :scheduled_at], 
                               name: :oban_jobs_queue_state_scheduled_index)
    create_if_not_exists index(:oban_jobs, [:state, :priority, :scheduled_at], 
                               name: :oban_jobs_state_priority_scheduled_index)
    
    # Add partial indexes for active records only
    execute """
    CREATE INDEX CONCURRENTLY IF NOT EXISTS jobs_active_index 
    ON jobs(created_at DESC) 
    WHERE state IN ('pending', 'running', 'scheduled');
    """
    
    execute """
    CREATE INDEX CONCURRENTLY IF NOT EXISTS job_steps_active_index 
    ON job_steps(created_at DESC) 
    WHERE state IN ('pending', 'running');
    """
    
    # Add composite indexes for common queries
    execute """
    CREATE INDEX CONCURRENTLY IF NOT EXISTS jobs_user_state_index 
    ON jobs(user_id, state, created_at DESC) 
    WHERE user_id IS NOT NULL;
    """
    
    # Add GIN index for JSONB columns if they exist
    execute """
    DO $$ 
    BEGIN
      IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'jobs' AND column_name = 'metadata' 
        AND data_type = 'jsonb'
      ) THEN
        CREATE INDEX CONCURRENTLY IF NOT EXISTS jobs_metadata_gin_index 
        ON jobs USING gin(metadata);
      END IF;
      
      IF EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'job_steps' AND column_name = 'result' 
        AND data_type = 'jsonb'
      ) THEN
        CREATE INDEX CONCURRENTLY IF NOT EXISTS job_steps_result_gin_index 
        ON job_steps USING gin(result);
      END IF;
    END $$;
    """
    
    # Update table statistics for query planner
    execute "ANALYZE jobs;"
    execute "ANALYZE job_steps;"
    execute "ANALYZE oban_jobs;"
  end

  def down do
    # Remove custom indexes
    execute "DROP INDEX IF EXISTS jobs_active_index;"
    execute "DROP INDEX IF EXISTS job_steps_active_index;"
    execute "DROP INDEX IF EXISTS jobs_user_state_index;"
    execute "DROP INDEX IF EXISTS jobs_metadata_gin_index;"
    execute "DROP INDEX IF EXISTS job_steps_result_gin_index;"
    
    # Remove regular indexes
    drop_if_exists index(:jobs, [:state])
    drop_if_exists index(:jobs, [:created_at])
    drop_if_exists index(:jobs, [:updated_at])
    drop_if_exists index(:jobs, [:state, :created_at])
    drop_if_exists index(:jobs, [:agent_name])
    drop_if_exists index(:jobs, [:status, :priority], name: :jobs_status_priority_index)
    
    drop_if_exists index(:job_steps, [:job_id])
    drop_if_exists index(:job_steps, [:state])
    drop_if_exists index(:job_steps, [:created_at])
    drop_if_exists index(:job_steps, [:job_id, :state])
    drop_if_exists index(:job_steps, [:gene_name])
    
    drop_if_exists index(:oban_jobs, [:queue, :state, :scheduled_at], 
                        name: :oban_jobs_queue_state_scheduled_index)
    drop_if_exists index(:oban_jobs, [:state, :priority, :scheduled_at], 
                        name: :oban_jobs_state_priority_scheduled_index)
  end
end
