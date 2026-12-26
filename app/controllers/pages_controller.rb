class PagesController < ApplicationController
  def privacy
    expires_in 1.day, public: false
  end
end
