require "test_helper"

class DataGrabbers::FidelityTest < ActiveSupport::TestCase
  TICKET_URL = "https://www.eventbrite.ie/e/antal-tickets-1"
  THIS_WEEK = "<h1>tuesday</h1><p>Louche. Bar 8pm [Free]</p>"

  def parse(body)
    DataGrabbers::Fidelity.parse(%(<div class="sqs-html-content">#{body}</div>))
  end

  test "reads a dated show with a ticket link" do
    travel_to Date.new(2026, 6, 1) do
      event = parse(%(<h1>FRIDAY 26 JUNE</h1><p>Antal [<a href="#{TICKET_URL}">Tickets</a>]</p>)).sole

      assert_equal "Antal", event[:title]
      assert_equal Date.new(2026, 6, 26), event[:event_date]
      assert_equal :available, event[:ticket_status]
      assert_equal TICKET_URL, event[:link_to_buy_ticket]
    end
  end

  test "keeps sold out shows that have no ticket link" do
    travel_to Date.new(2026, 12, 22) do
      events = parse(<<~HTML)
        <h1>NEW YEARS EVE</h1><p>Mount Kimbie, DJ Deece [Sold out]</p>
        <h1>SATURDAY 9 JANUARY</h1><p>Mr Scruff &amp; MC Kwasi [Sold out]</p>
      HTML

      assert_equal [ "Mount Kimbie, DJ Deece", "Mr Scruff & MC Kwasi" ], events.pluck(:title)
      assert_equal [ Date.new(2026, 12, 31), Date.new(2027, 1, 9) ], events.pluck(:event_date)
      assert_equal [ :sold_out ], events.pluck(:ticket_status).uniq
      assert_equal [ DataGrabbers::Fidelity::EVENTS_URL ], events.pluck(:more_info).uniq
    end
  end

  test "keeps the right years when a past show is still listed in the new year" do
    travel_to Date.new(2027, 1, 2) do
      events = parse(<<~HTML)
        <h1>NEW YEAR’S EVE</h1><p>Mount Kimbie [Sold out]</p>
        <h1>SATURDAY 9 JANUARY</h1><p>Mr Scruff [Sold out]</p>
      HTML

      assert_equal [ Date.new(2026, 12, 31), Date.new(2027, 1, 9) ], events.pluck(:event_date)
    end
  end

  test "skips undated, free and unannounced nights" do
    assert_empty parse(<<~HTML)
      #{THIS_WEEK}
      <h1>FRIDAY 26 JUNE</h1><p>DJ Deece [Free]</p>
      <h1>SATURDAY 27 JUNE</h1><p>TBA [<a href="#{TICKET_URL}">Tickets</a>]</p>
    HTML
  end

  test "raises when the page has no day headings" do
    assert_raises(RuntimeError) { parse("<h2>Something else</h2>") }
  end
end
