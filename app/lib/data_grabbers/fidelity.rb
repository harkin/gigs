module DataGrabbers
  class Fidelity
    EVENTS_URL = "https://www.fidelitybar.ie/whats-on"
    DAY_NAME = /\b(?:#{Date::DAYNAMES.join("|")})\b/i
    NEW_YEARS_EVE = /new year['’]?s eve/i
    SOLD_OUT = /\[\s*sold out\s*\]/i

    def self.get_events
      # Most nights are free, so there are spells with no ticketed show listed.
      Store.replace(:fidelity, min_count: 0) { parse(Faraday.get(EVENTS_URL).body) }
    end

    # Dated shows are <h1>FRIDAY 26 JUNE</h1><p>Antal [<a>Tickets</a>]</p> pairs,
    # with the link replaced by plain "[Sold out]" once they sell out. The "This
    # Week" headings are bare day names, so they fall out of the date match.
    def self.parse(html)
      headings = Nokogiri::HTML(html).css("div.sqs-html-content h1")
      if headings.none? { |heading| heading.text.match?(DAY_NAME) }
        raise "fidelity: no day headings found — markup likely changed"
      end

      headings.filter_map do |heading|
        event_date = parse_date(heading.text)
        para = heading.next_element
        next unless event_date && para&.name == "p"

        link = para.css("a").map { |a| a["href"].to_s }.find { |href| href.include?("eventbrite") }
        sold_out = para.text.match?(SOLD_OUT)
        next unless link || sold_out

        title = para.text.split("[").first.to_s.strip
        next if title.blank? || title.casecmp?("TBA")

        {
          title: title,
          event_date: event_date,
          price: nil,
          ticket_status: sold_out ? :sold_out : :available,
          link_to_buy_ticket: link,
          # Always the listing page, so a show keeps its identity when selling
          # out removes its ticket link.
          more_info: EVENTS_URL,
          venue: :fidelity
        }
      end
    end

    def self.parse_date(text)
      if text.match?(NEW_YEARS_EVE)
        month, day = 12, 31
      else
        match = text.match(/(\d{1,2})\s+([A-Za-z]+)/)
        month = match && Date::MONTHNAMES.index(match[2].capitalize)
        return unless month

        day = match[1].to_i
      end

      # No year is shown. Allow a month's grace so a show left up after it has
      # happened isn't taken for next year's.
      earliest = Date.current - 1.month
      passed = ([ month, day ] <=> [ earliest.month, earliest.day ]).negative?
      Date.new(passed ? earliest.year + 1 : earliest.year, month, day)
    end
  end
end
