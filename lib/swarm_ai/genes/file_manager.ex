defmodule SwarmAI.Genes.FileManager do
  @moduledoc """
  FileManager gene for file system operations.
  
  Capabilities:
  - Read/write files safely
  - Directory operations
  - File metadata and permissions
  - Path validation and sanitization
  - Batch file operations
  """

  @allowed_extensions [".txt", ".json", ".csv", ".xml", ".yaml", ".yml", ".md", ".log"]
  @max_file_size 10 * 1024 * 1024  # 10MB limit

  @doc """
  Read file contents safely with validation.
  
  ## Examples
  
      iex> FileManager.read_file("data/sample.txt")
      {:ok, "file contents"}
      
      iex> FileManager.read_file("../../../etc/passwd")
      {:error, "Path not allowed: outside safe directory"}
  """
  def read_file(path) when is_binary(path) do
    with {:ok, safe_path} <- validate_path(path),
         {:ok, _} <- check_file_exists(safe_path),
         {:ok, _} <- check_file_size(safe_path) do
      try do
        content = File.read!(safe_path)
        {:ok, content}
      rescue
        e -> {:error, "Failed to read file: #{Exception.message(e)}"}
      end
    end
  end

  @doc """
  Write content to file safely with validation.
  
  ## Examples
  
      iex> FileManager.write_file("output/result.txt", "Hello World")
      {:ok, "File written successfully"}
  """
  def write_file(path, content) when is_binary(path) and is_binary(content) do
    with {:ok, safe_path} <- validate_path(path),
         {:ok, _} <- ensure_directory_exists(safe_path),
         {:ok, _} <- check_content_size(content) do
      try do
        File.write!(safe_path, content)
        {:ok, "File written successfully"}
      rescue
        e -> {:error, "Failed to write file: #{Exception.message(e)}"}
      end
    end
  end

  @doc """
  List files in directory with filtering options.
  
  ## Examples
  
      iex> FileManager.list_files("data/", %{extension: ".txt", limit: 10})
      {:ok, ["file1.txt", "file2.txt"]}
  """
  def list_files(directory, options \\ %{}) when is_binary(directory) do
    with {:ok, safe_dir} <- validate_directory_path(directory) do
      try do
        files = safe_dir
        |> File.ls!()
        |> filter_files(options)
        |> limit_results(options)
        
        {:ok, files}
      rescue
        e -> {:error, "Failed to list files: #{Exception.message(e)}"}
      end
    end
  end

  @doc """
  Get file metadata (size, modified time, permissions).
  
  ## Examples
  
      iex> FileManager.file_info("data/sample.txt")
      {:ok, %{size: 1024, modified: ~N[2023-01-01 12:00:00], type: :regular}}
  """
  def file_info(path) when is_binary(path) do
    with {:ok, safe_path} <- validate_path(path) do
      try do
        stat = File.stat!(safe_path)
        info = %{
          size: stat.size,
          modified: stat.mtime,
          type: stat.type,
          access: stat.access,
          mode: stat.mode
        }
        {:ok, info}
      rescue
        e -> {:error, "Failed to get file info: #{Exception.message(e)}"}
      end
    end
  end

  @doc """
  Copy file from source to destination.
  
  ## Examples
  
      iex> FileManager.copy_file("source.txt", "backup/source.txt")
      {:ok, "File copied successfully"}
  """
  def copy_file(source, destination) when is_binary(source) and is_binary(destination) do
    with {:ok, safe_source} <- validate_path(source),
         {:ok, safe_dest} <- validate_path(destination),
         {:ok, _} <- check_file_exists(safe_source),
         {:ok, _} <- ensure_directory_exists(safe_dest) do
      try do
        File.cp!(safe_source, safe_dest)
        {:ok, "File copied successfully"}
      rescue
        e -> {:error, "Failed to copy file: #{Exception.message(e)}"}
      end
    end
  end

  @doc """
  Delete file safely.
  
  ## Examples
  
      iex> FileManager.delete_file("temp/old_file.txt")
      {:ok, "File deleted successfully"}
  """
  def delete_file(path) when is_binary(path) do
    with {:ok, safe_path} <- validate_path(path),
         {:ok, _} <- check_file_exists(safe_path) do
      try do
        File.rm!(safe_path)
        {:ok, "File deleted successfully"}
      rescue
        e -> {:error, "Failed to delete file: #{Exception.message(e)}"}
      end
    end
  end

  @doc """
  Create directory with parents if needed.
  
  ## Examples
  
      iex> FileManager.create_directory("data/output/results")
      {:ok, "Directory created successfully"}
  """
  def create_directory(path) when is_binary(path) do
    with {:ok, safe_path} <- validate_directory_path(path) do
      try do
        File.mkdir_p!(safe_path)
        {:ok, "Directory created successfully"}
      rescue
        e -> {:error, "Failed to create directory: #{Exception.message(e)}"}
      end
    end
  end

  # Private helper functions

  defp validate_path(path) do
    safe_base = Path.join([File.cwd!(), "data"])
    expanded_path = Path.expand(path, safe_base)
    
    cond do
      not String.starts_with?(expanded_path, safe_base) ->
        {:error, "Path not allowed: outside safe directory"}
      
      not valid_extension?(expanded_path) ->
        {:error, "File extension not allowed"}
      
      String.contains?(path, ["../", "..\\"]) ->
        {:error, "Path traversal not allowed"}
      
      true ->
        {:ok, expanded_path}
    end
  end

  defp validate_directory_path(path) do
    safe_base = Path.join([File.cwd!(), "data"])
    expanded_path = Path.expand(path, safe_base)
    
    cond do
      not String.starts_with?(expanded_path, safe_base) ->
        {:error, "Directory path not allowed: outside safe directory"}
      
      String.contains?(path, ["../", "..\\"]) ->
        {:error, "Path traversal not allowed"}
      
      true ->
        {:ok, expanded_path}
    end
  end

  defp valid_extension?(path) do
    ext = Path.extname(path) |> String.downcase()
    ext in @allowed_extensions or ext == ""
  end

  defp check_file_exists(path) do
    if File.exists?(path) do
      {:ok, true}
    else
      {:error, "File does not exist"}
    end
  end

  defp check_file_size(path) do
    case File.stat(path) do
      {:ok, %{size: size}} when size <= @max_file_size -> {:ok, size}
      {:ok, %{size: size}} -> {:error, "File too large: #{size} bytes (max: #{@max_file_size})"}
      {:error, reason} -> {:error, "Cannot check file size: #{reason}"}
    end
  end

  defp check_content_size(content) do
    size = byte_size(content)
    if size <= @max_file_size do
      {:ok, size}
    else
      {:error, "Content too large: #{size} bytes (max: #{@max_file_size})"}
    end
  end

  defp ensure_directory_exists(file_path) do
    dir = Path.dirname(file_path)
    try do
      File.mkdir_p!(dir)
      {:ok, dir}
    rescue
      e -> {:error, "Failed to create directory: #{Exception.message(e)}"}
    end
  end

  defp filter_files(files, %{extension: ext}) do
    Enum.filter(files, fn file ->
      Path.extname(file) |> String.downcase() == String.downcase(ext)
    end)
  end
  defp filter_files(files, _), do: files

  defp limit_results(files, %{limit: limit}) when is_integer(limit) do
    Enum.take(files, limit)
  end
  defp limit_results(files, _), do: files
end
