require 'rails_helper'

RSpec.describe Ability do
  describe 'Admin user' do
    let(:user) { create(:user, :admin) }
    let(:ability) { Ability.new(user) }

    it 'can manage all' do
      expect(ability.can?(:manage, Electric)).to be true
      expect(ability.can?(:manage, Building)).to be true
      expect(ability.can?(:manage, Plumbing)).to be true
    end

    it 'can delete all' do
      expect(ability.can?(:delete, Electric)).to be true
      expect(ability.can?(:delete, Building)).to be true
    end

    it 'can manage roles' do
      expect(ability.can?(:manage_roles, User)).to be true
    end
  end

  describe 'Manager user' do
    let(:user) { create(:user, :manager) }
    let(:ability) { Ability.new(user) }

    it 'can read all permits' do
      expect(ability.can?(:read, Electric)).to be true
      expect(ability.can?(:read, Building)).to be true
      expect(ability.can?(:read, Plumbing)).to be true
    end

    it 'can create permits' do
      expect(ability.can?(:create, Electric)).to be true
      expect(ability.can?(:create, Building)).to be true
      expect(ability.can?(:create, Plumbing)).to be true
    end

    it 'can update all permit types' do
      expect(ability.can?(:update, Electric)).to be true
      expect(ability.can?(:update, Building)).to be true
      expect(ability.can?(:update, Plumbing)).to be true
    end

    it 'can edit all permit types' do
      expect(ability.can?(:edit, Electric)).to be true
      expect(ability.can?(:edit, Building)).to be true
      expect(ability.can?(:edit, Plumbing)).to be true
    end

    it 'cannot delete permits' do
      expect(ability.can?(:delete, Electric)).to be false
      expect(ability.can?(:delete, Building)).to be false
      expect(ability.can?(:delete, Plumbing)).to be false
    end

    it 'can manage Appsetting' do
      expect(ability.can?(:manage, Appsetting)).to be true
    end
  end

  describe 'Electric Inspector' do
    let(:user) { create(:user, :electric_inspector) }
    let(:ability) { Ability.new(user) }

    it 'can manage Electric permits' do
      expect(ability.can?(:manage, Electric)).to be true
    end

    it 'can read Building and Plumbing permits' do
      expect(ability.can?(:read, Building)).to be true
      expect(ability.can?(:read, Plumbing)).to be true
    end

    it 'cannot edit Building permits' do
      expect(ability.can?(:edit, Building)).to be false
    end

    it 'cannot edit Plumbing permits' do
      expect(ability.can?(:edit, Plumbing)).to be false
    end

    it 'cannot delete' do
      expect(ability.can?(:delete, Electric)).to be false
    end

    it 'can create documents, templates, and tickets' do
      expect(ability.can?(:create, Document)).to be true
      expect(ability.can?(:create, Document.new)).to be true
      expect(ability.can?(:create, Doctype)).to be true
      expect(ability.can?(:create, Ticket)).to be true
      expect(ability.can?(:create, Ticket.new)).to be true
    end
  end

  describe 'Building Inspector' do
    let(:user) { create(:user, :building_inspector) }
    let(:ability) { Ability.new(user) }

    it 'can manage Building permits' do
      expect(ability.can?(:manage, Building)).to be true
    end

    it 'can read Electric and Plumbing permits' do
      expect(ability.can?(:read, Electric)).to be true
      expect(ability.can?(:read, Plumbing)).to be true
    end

    it 'cannot edit Electric permits' do
      expect(ability.can?(:edit, Electric)).to be false
    end

    it 'cannot edit Plumbing permits' do
      expect(ability.can?(:edit, Plumbing)).to be false
    end
  end

  describe 'Plumbing Inspector' do
    let(:user) { create(:user, :plumbing_inspector) }
    let(:ability) { Ability.new(user) }

    it 'can manage Plumbing permits' do
      expect(ability.can?(:manage, Plumbing)).to be true
    end

    it 'can read Electric and Building permits' do
      expect(ability.can?(:read, Electric)).to be true
      expect(ability.can?(:read, Building)).to be true
    end

    it 'cannot edit Electric permits' do
      expect(ability.can?(:edit, Electric)).to be false
    end

    it 'cannot edit Building permits' do
      expect(ability.can?(:edit, Building)).to be false
    end
  end

  describe 'Electric Inspector who is also Manager' do
    let(:user) { create(:user, :electric_inspector, :manager) }
    let(:ability) { Ability.new(user) }

    it 'can edit Building permits (Manager overrides inspector restrictions)' do
      expect(ability.can?(:edit, Building)).to be true
    end

    it 'can edit Plumbing permits (Manager overrides inspector restrictions)' do
      expect(ability.can?(:edit, Plumbing)).to be true
    end

    it 'can edit Electric permits' do
      expect(ability.can?(:edit, Electric)).to be true
    end

    it 'cannot delete permits' do
      expect(ability.can?(:delete, Electric)).to be false
      expect(ability.can?(:delete, Building)).to be false
    end
  end

  describe 'Building Inspector who is also Manager' do
    let(:user) { create(:user, :building_inspector, :manager) }
    let(:ability) { Ability.new(user) }

    it 'can edit Electric permits (Manager overrides inspector restrictions)' do
      expect(ability.can?(:edit, Electric)).to be true
    end

    it 'can edit Plumbing permits (Manager overrides inspector restrictions)' do
      expect(ability.can?(:edit, Plumbing)).to be true
    end

    it 'can edit Building permits' do
      expect(ability.can?(:edit, Building)).to be true
    end
  end

  describe 'Plumbing Inspector who is also Manager' do
    let(:user) { create(:user, :plumbing_inspector, :manager) }
    let(:ability) { Ability.new(user) }

    it 'can edit Electric permits (Manager overrides inspector restrictions)' do
      expect(ability.can?(:edit, Electric)).to be true
    end

    it 'can edit Building permits (Manager overrides inspector restrictions)' do
      expect(ability.can?(:edit, Building)).to be true
    end

    it 'can edit Plumbing permits' do
      expect(ability.can?(:edit, Plumbing)).to be true
    end
  end

  describe 'Clerk user' do
    let(:user) { create(:user, :clerk) }
    let(:ability) { Ability.new(user) }

    it 'has read access to permits' do
      expect(ability.can?(:read, Electric)).to be true
      expect(ability.can?(:read, Building)).to be true
      expect(ability.can?(:read, Plumbing)).to be true
    end
  end

  describe 'Contractor user' do
    let(:contractor) { create(:contractor) }
    let(:ability) { Ability.new(contractor) }

    it 'can read permits' do
      expect(ability.can?(:read, Electric)).to be true
    end
  end
end