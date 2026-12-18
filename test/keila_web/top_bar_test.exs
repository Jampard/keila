defmodule KeilaWeb.TopBarTest do
  use KeilaWeb.ConnCase, async: false

  @bar ~s{<nav class="endo-test-bar">Bar</nav>}

  setup do
    previous = Application.get_env(:keila, KeilaWeb.TopBar)

    on_exit(fn ->
      if previous,
        do: Application.put_env(:keila, KeilaWeb.TopBar, previous),
        else: Application.delete_env(:keila, KeilaWeb.TopBar)
    end)

    :ok
  end

  defp put_bar(config), do: Application.put_env(:keila, KeilaWeb.TopBar, config)

  defp before_menu?(html) do
    {bar, _} = :binary.match(html, "endo-test-bar")
    [{menu, _}] = Regex.run(~r{id="main-menu"|<header}, html, return: :index)
    bar < menu
  end

  defp assert_brand_marked(html) do
    assert [_, brand] = Regex.run(~r{<div data-endo-brand[^>]*>(.*?)</div>}s, html)
    assert brand =~ "Keila"
    assert length(Regex.scan(~r{data-endo-brand}, html)) == 1
  end

  @tag :top_bar
  test "the login page renders no bar when unconfigured", %{conn: conn} do
    with_seed()
    put_bar([])

    html = conn |> get(Routes.auth_path(conn, :login)) |> html_response(200)
    refute html =~ "endo-test-bar"
    refute html =~ "--endo-mbar-h"
  end

  @tag :top_bar
  test "the login page renders the configured bar above the menu", %{conn: conn} do
    with_seed()
    put_bar(html: @bar)

    html = conn |> get(Routes.auth_path(conn, :login)) |> html_response(200)
    assert html =~ @bar
    assert before_menu?(html)
    assert_brand_marked(html)
  end

  @tag :top_bar
  test "a signed-in page renders the configured bar above the menu", %{conn: conn} do
    conn = with_login(conn)
    put_bar(html: @bar)

    html = conn |> get(Routes.project_path(conn, :index)) |> html_response(200)
    assert html =~ @bar
    assert before_menu?(html)
  end

  @tag :top_bar
  test "the menu marks only Keila's brand for the bar to hide", %{conn: conn} do
    conn = with_login(conn)
    put_bar(html: @bar)

    html = conn |> get(Routes.project_path(conn, :index)) |> html_response(200)
    assert_brand_marked(html)
  end
end
