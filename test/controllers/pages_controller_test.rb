require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  test "should get privacy policy" do
    get privacy_url

    assert_response :success
    assert_select "title", "Privacy Policy · Dublin Gigs"
    assert_select "h1", "Privacy Policy"
    assert_includes response.body, "No data is collected, tracked, or shared with anyone."
    assert_select "a[href='#{root_path}']"
  end

  test "index links to the privacy policy" do
    get root_url

    assert_response :success
    assert_select "footer a[href='#{privacy_path}']", text: "Privacy policy"
  end
end
