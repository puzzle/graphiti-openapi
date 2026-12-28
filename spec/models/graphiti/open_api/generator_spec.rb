require "spec_helper"

RSpec.describe Graphiti::OpenApi::Generator do
  subject(:instance) do
    described_class.new(schema: graphiti_schema,
                        jsonapi: jsonapi_schema,)
  end

  its(:resources) { is_expected.to be_a Graphiti::OpenApi::Resources }
  its(:endpoints) { is_expected.to be_a Hash }
  its(:types) { is_expected.to be_a Hash }

  describe "#to_openapi" do
    subject(:output) { instance.to_openapi(format: format) }

    context "(format: :yaml)" do
      let(:format) { :yaml }

      it { is_expected.to match /\Aopenapi:/ }
    end

    context "with relationships supporting where_exists" do
      let(:format) { :json }
      let(:graphiti_schema) do
        schema = super()
        schema[:resources].first[:relationships] = {
          owner: {type: "belongs_to", description: nil, resource: "EntityResource"},
        }
        schema
      end

      let(:reference) { {'$ref': "#/components/parameters/entities_where_exists"} }

      before do
        stub_const("EntityResource", Class.new do
          def self.where_exists_supported?(_relationship) = true
        end)
      end

      it "offers where_exists on the index action only" do
        expect(output.dig(:paths, "/api/entities", :get, :parameters)).to include(reference)
        expect(output.dig(:paths, "/api/entities/{id}", :get, :parameters)).not_to include(reference)
      end
    end
  end
end
