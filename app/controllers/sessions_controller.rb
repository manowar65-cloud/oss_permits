class SessionsController < ApplicationController
  # Skip authentication for all actions since this handles login landing
  skip_before_action :authenticate_any!, raise: false
  layout 'sessions'

  def landing
    # Landing page for choosing between user and contractor login
  end
end