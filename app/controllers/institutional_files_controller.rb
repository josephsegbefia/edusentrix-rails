# frozen_string_literal: true

# Authorized download surface for institutional files.
# Default Active Storage blob routes are disabled for protected document access.
class InstitutionalFilesController < ApplicationController
  def show
    payload = Storage::DownloadToken.verify(params[:token].to_s)
    unless payload
      head :unauthorized
      return
    end

    user = User.find_by(id: payload[:user_id], status: "active")
    membership = Membership.find_by(id: payload[:membership_id], user_id: user&.id, status: "active")
    organisation = Organisation.find_by(id: payload[:organisation_id], status: "active")
    school = payload[:school_id].present? ? School.find_by(id: payload[:school_id]) : nil

    unless user && membership && organisation
      head :unauthorized
      return
    end

    Current.establish!(
      actor: user,
      membership: membership,
      organisation: organisation,
      school: school
    )

    file = InstitutionalFile.find_by(id: params[:id])
    unless file && file.id.to_s == payload[:file_id].to_s
      head :not_found
      return
    end

    unless Storage::AccessGate.new.allow_download?(file)
      head :forbidden
      return
    end

    unless file.document.attached?
      head :not_found
      return
    end

    send_data file.document.download,
              filename: file.original_filename,
              type: file.content_type,
              disposition: "attachment"

  ensure
    Current.reset
  end
end
