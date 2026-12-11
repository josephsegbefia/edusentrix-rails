# frozen_string_literal: true

module Authorization
  # Central authorization interface for controllers, jobs and services.
  class Gate
    def initialize(
      actor: Current.actor,
      membership: Current.membership,
      organisation: Current.organisation,
      school: Current.school,
      campus: Current.campus,
      platform_context: Current.platform_context
    )
      @actor = actor
      @membership = membership
      @organisation = organisation
      @school = school
      @campus = campus
      @platform_context = platform_context
    end

    def allow?(permission_key)
      decide(permission_key).allowed?
    end

    def authorize!(permission_key)
      decision = decide(permission_key)
      return true if decision.allowed?

      raise decision.error_class, decision.reason
    end

    def decide(permission_key)
      unless PermissionCatalogue.known?(permission_key)
        return Decision.new(false, "unknown permission", Authorization::UnknownPermission)
      end

      return deny("missing actor") if @actor.blank?
      return deny("inactive identity") unless @actor.active?

      permission = PermissionCatalogue.fetch(permission_key)

      if permission.domain == "platform" || permission.applicable_scopes == %w[platform]
        return decide_platform(permission_key)
      end

      return deny("missing institutional context") if @organisation.blank? && !@platform_context
      return deny("inactive organisation") if @organisation && !@organisation.active?
      return deny("inactive school") if @school && !@school.active?
      return deny("inactive campus") if @campus && !@campus.active?
      return deny("missing active membership") if @membership.blank? || !@membership.active?
      return deny("membership user mismatch") if @membership.user_id != @actor.id
      return deny("membership organisation mismatch") if @membership.organisation_id != @organisation.id

      if @school && !membership_covers_school?
        return deny("membership does not cover school")
      end

      if @campus && !membership_covers_campus?
        return deny("membership does not cover campus")
      end

      unless permission.applicable_scopes.include?(@membership.scope_type)
        return deny("permission not applicable to membership scope")
      end

      granted = effective_permissions
      return deny("permission not granted") unless granted.include?(permission_key)

      # Entitlement boundary — fail closed until commercial entitlements exist.
      unless Entitlements::Gate.allows?(permission_key, organisation: @organisation, school: @school)
        return deny("solution entitlement missing")
      end

      Decision.new(true, "allowed", nil)
    end

    def effective_permissions
      return RoleCatalogue::PLATFORM_PERMISSIONS.dup if @platform_context && @actor&.platform_operator?

      return [] if @membership.blank?

      role_keys = @membership.role_assignments.map(&:role_key)
      permissions = applicable_permission_keys(RoleCatalogue.permissions_for(role_keys))

      @membership.permission_overrides.each do |override|
        next unless PermissionCatalogue.known?(override.permission_key)

        if override.effect == "grant"
          permissions |= applicable_permission_keys([ override.permission_key ])
        else
          permissions -= [ override.permission_key ]
        end
      end

      permissions
    end

    Decision = Data.define(:allowed, :reason, :error_class) do
      def allowed?
        allowed
      end
    end

    private

    def decide_platform(permission_key)
      return deny("platform context required") unless @platform_context
      return deny("platform operator required") unless @actor.platform_operator?
      return deny("platform permission not granted") unless RoleCatalogue::PLATFORM_PERMISSIONS.include?(permission_key)

      Decision.new(true, "allowed", nil)
    end

    def membership_covers_school?
      return true if @membership.scope_type == "organisation"
      @membership.school_id == @school.id
    end

    def membership_covers_campus?
      case @membership.scope_type
      when "organisation"
        @campus.organisation_id == @membership.organisation_id
      when "school"
        @membership.school_id == @campus.school_id
      when "campus"
        @membership.campus_id == @campus.id
      else
        false
      end
    end

    def deny(reason)
      Decision.new(false, reason, Authorization::Denied)
    end

    def applicable_permission_keys(keys)
      scope_type = @membership.scope_type
      keys.select do |key|
        PermissionCatalogue.fetch(key).applicable_scopes.include?(scope_type)
      end
    end
  end
end
