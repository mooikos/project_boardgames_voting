# frozen_string_literal: true

module BoardgamesVoting
  module GroupInvitations
    Invitation = Data.define(
      :id,
      :group_id,
      :group_name,
      :inviter_id,
      :inviter_name,
      :invitee_id,
      :invitee_name,
      :created_at
    )
  end
end
