require "spec_helper"

RSpec.describe Graphiti::OpenApi::Resource do
  subject(:instance) { Graphiti::OpenApi::Generator.new(schema: graphiti_schema).resources.by_model("Entity") }

  it { is_expected.to be_a described_class }

  its(:extra_attributes) { is_expected.to include(:computational_expensive_attribute) }

  context "#to_schema" do
    subject(:schema) { instance.to_schema }

    context "extra attribute" do
      it 'property is present' do
        expect(schema.dig("entities", :properties)).to be_key(:computational_expensive_attribute)
      end

      it 'property has "extra field" notice in description' do
        description = schema.dig("entities", :properties, :computational_expensive_attribute, :description)
        expect(description).to match(/will only be present if requested explicitely with the `extra_fields\[entities\]`/)
      end

      it 'is listed in "entities_extra_attribute" enum' do
        expect(schema.dig("entities_extra_attribute", :enum)).to include(:computational_expensive_attribute)
      end
    end
  end

  context "#to_parameters" do
    subject(:parameters) { instance.to_parameters }

    it "has no where_exists parameter" do
      expect(parameters).not_to be_key(:entities_where_exists)
    end

    context "with relationships supporting where_exists" do
      let(:graphiti_schema) do
        schema = super()
        schema[:resources].first[:relationships] = {
          owner: {type: "belongs_to", description: nil, resource: "EntityResource"},
          tags: {type: "has_many", description: nil, resource: "EntityResource"},
          parent: {type: "belongs_to", description: nil, resource: "EntityResource"},
        }
        schema
      end

      before do
        stub_const("EntityResource", Class.new do
          def self.where_exists_supported?(relationship) = relationship != :parent
        end)
      end

      it "lists them in the where_exists parameter" do
        parameter = parameters[:entities_where_exists]
        expect(parameter).to include(name: :where_exists, in: :query)
        expect(parameter.dig(:schema, :items, :enum)).to eq(%w[owner tags])
      end
    end
  end
end
