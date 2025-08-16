
defmodule SwarmAIWeb.APIController do
  use Phoenix.Controller
  alias SwarmAI.Orchestrator
  alias SwarmAI.Repo
  alias Oban.Job
  def create_job(conn, %{"playbook" => path} = params) do
    required_token = System.get_env("SWARMAI_API_TOKEN")
    conn_token = get_req_header(conn, "authorization") |> List.first()
    cond do
      is_binary(required_token) and (conn_token != "Bearer " <> required_token) ->
        conn |> put_status(401) |> json(%{error: "Unauthorized"})
      true ->
        tenant = Map.get(params, "tenant")
        {:ok, %Oban.Job{id: jid}} =
          Oban.insert(SwarmAI.Oban.AgentRunnerJob.new(%{"playbook_path" => path, "tenant" => tenant}))
        json(conn, %{status: "enqueued", job_id: jid})
    end
  end

  def show_job(conn, %{"id" => _id}) do
    with id when is_binary(id) <- conn.params["id"],
         {id_int, ""} <- Integer.parse(id) do
      try do
        job = SwarmAI.Jobs.get_job_with_steps!(id_int)
        json(conn, %{
          id: job.id,
          engine: job.engine,
          state: job.state,
          playbook_path: job.playbook_path,
          steps: Enum.map(job.steps, fn s -> %{
            id: s.step_id,
            role: s.role,
            deps: s.deps,
            state: s.state,
            result: s.result,
            error: s.error
          } end)
        })
      rescue
        Ecto.NoResultsError -> json(conn, %{error: "job_not_found"})
      end
    else
      _ -> json(conn, %{error: "invalid_id"})
    end
  end

  def oban_job(conn, %{"id" => _id}) do
    with id when is_binary(id) <- conn.params["id"],
         {id_int, ""} <- Integer.parse(id) do
      case Repo.get(Job, id_int) do
        %Job{} = j ->
          json(conn, %{
            id: j.id,
            queue: j.queue,
            state: j.state,
            worker: j.worker,
            scheduled_at: j.scheduled_at,
            attempted_at: j.attempted_at
          })
        nil -> json(conn, %{error: "oban_job_not_found"})
      end
    else
      _ -> json(conn, %{error: "invalid_id"})
    end
  end
end
