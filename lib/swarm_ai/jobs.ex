defmodule SwarmAI.Jobs do
  @moduledoc """
  Minimal persistence helpers for DAG jobs and steps.
  """

  import Ecto.Query, warn: false
  alias SwarmAI.{Repo, Job, JobStep}

  def create_job!(attrs) do
    %Job{} |> Job.changeset(attrs) |> Repo.insert!()
  end

  def create_steps!(job, steps) when is_list(steps) do
    now = NaiveDateTime.utc_now() |> NaiveDateTime.truncate(:second)
    entries = Enum.map(steps, fn %{id: id, role: role, deps: deps, params: params} ->
      %{
        job_id: job.id,
        step_id: id,
        role: role,
        deps: deps || [],
        params: params || %{},
        state: "pending",
        inserted_at: now,
        updated_at: now
      }
    end)
    Repo.insert_all(JobStep, entries)
    :ok
  end

  def update_step_state!(job_id, step_id, attrs) do
    step = Repo.get_by!(JobStep, job_id: job_id, step_id: step_id)
    step |> JobStep.changeset(attrs) |> Repo.update!()
  end

  def update_job_state!(job_id, attrs) do
    job = Repo.get!(Job, job_id)
    job |> Job.changeset(attrs) |> Repo.update!()
  end

  def get_job_with_steps!(id) do
    Repo.one!(from j in Job, where: j.id == ^id, preload: [:steps])
  end
end


