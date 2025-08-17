
defmodule SwarmAI.ReleaseTasks do
  @moduledoc false

  def db_setup do
    IO.puts("[ReleaseTasks] Running database migrations…")
    load_app()
    repos()
    |> Enum.each(fn repo ->
      {:ok, _, _} = Ecto.Migrator.with_repo(repo, fn repo -> Ecto.Migrator.run(repo, :up, all: true) end)
    end)
    IO.puts("[ReleaseTasks] Migrations complete.")
  end

  def seed do
    IO.puts("[ReleaseTasks] Seed complete.")
  end

  defp repos, do: Application.fetch_env!(:swarm_ai, :ecto_repos)

  defp load_app do
    Application.load(:swarm_ai)
    for app <- Application.spec(:swarm_ai, :applications) || [] do
      {:ok, _} = Application.ensure_all_started(app)
    end
  end
end
