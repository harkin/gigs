module DataGrabbers
  class FairviewPark
    def self.get_events
      TicketmasterDiscovery.get_events(venue_id: "KovZ917AJcx", venue: :fairview_park)
    end
  end
end
