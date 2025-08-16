defmodule SwarmAI.Oban.AgentRunnerJob do
  use Oban.Worker, queue: :default, max_attempts: 3

  alias SwarmAI.{Orchestrator}

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"playbook_path" => path} = args}) do
    tenant = Map.get(args, "tenant")
    # Run depending on engine
    pb = SwarmAI.PlaybookLoader.load!(path)
    case Orchestrator.detect_engine(pb) do
      :dag ->
        {_job_id, _results} = SwarmAI.DAGRunner.run(path, tenant)
        :ok
      :linear ->
        _results = Orchestrator.run_playbook!(path, tenant)
        :ok
    end
  end
end


