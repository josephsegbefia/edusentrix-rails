# frozen_string_literal: true

module Cable
  # Server-side subscription authorization with live membership verification.
  class SubscriptionAuthorizer
    def initialize(user:, membership:)
      @user = user
      @membership = membership
    end

    def allow_school_stream?(school_id)
      return false if @user.blank? || !@user.active?
      return false if school_id.blank?

      school = School.find_by(id: school_id)
      return false if school.blank? || !school.active?

      membership = reload_membership
      return false if membership.blank? || !membership.active?
      return false if membership.organisation_id != school.organisation_id

      case membership.scope_type
      when "organisation"
        true
      when "school"
        membership.school_id == school.id
      when "campus"
        membership.school_id == school.id
      else
        false
      end
    end

    def allow_user_stream?(user_id)
      return false if @user.blank? || !@user.active?
      @user.id.to_s == user_id.to_s
    end

    private

    def reload_membership
      return nil if @membership.blank?

      Membership.find_by(id: @membership.id)
    end
  end
end
