# frozen_string_literal: true

# KLaOS — Normaliza identifier em branco do Contact para NULL.
#
# O form de contato (campo "Código do cliente (Tenex)") passou a enviar
# identifier='' quando o atendente não preenche. O índice único
# uniq_identifier_per_account_contact (identifier, account_id) NÃO exclui
# string vazia (ao contrário do index_contacts_on_nonempty_fields do
# Chatwoot), então o 1º contato salvo sem código grava '' e, do 2º em
# diante, salvar QUALQUER contato sem código bate no índice →
# ActiveRecord::RecordNotUnique → 500 "erro ao salvar dados".
#
# NULL pode repetir (índice único ignora NULL), '' não. Coagir blank→nil
# no before_validation blinda TODOS os escritores (form, cobrar-agora,
# API, import), não só o front. Roda antes da validação de uniqueness.

module KlaosContactIdentifierBlankToNil
  extend ActiveSupport::Concern

  included do
    before_validation :klaos_blank_identifier_to_nil
  end

  private

  def klaos_blank_identifier_to_nil
    self.identifier = nil if identifier.blank?
  end
end

Rails.application.config.to_prepare do
  next unless defined?(Contact)
  next if Contact.include?(KlaosContactIdentifierBlankToNil)

  Contact.include(KlaosContactIdentifierBlankToNil)
  Rails.logger.info '[KlaosContactIdentifierBlankToNil] included on Contact'
end
