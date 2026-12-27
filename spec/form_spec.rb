require_relative "./spec_helper"

describe Gourami::Form do
  describe "boolean defaults" do
    let(:form_class) { Class.new(Gourami::Form) }

    it "keeps the existing provided state for booleans without a default" do
      form_class.attribute(:enabled, :type => :boolean)
      form = form_class.new(:enabled => true)
      form.set_attributes({})
      assert_equal({ :enabled => false }, form.provided_attributes)
    end

    it "uses a class default when resetting a required boolean" do
      form_class.set_default_attribute_options(:boolean, :default => true)
      form_class.attribute(:enabled, :type => :boolean, :required => true)
      form = form_class.new(:enabled => false)
      form.set_attributes({})
      assert_equal(true, form.enabled)
      assert_equal({}, form.provided_attributes)
    end

    it "uses the default only for an omitted value when nil is coerced to false" do
      form_class.attribute(:enabled, :type => :boolean, :default => true)
      form = form_class.new
      assert_equal(true, form.enabled?)
      assert_equal({}, form.provided_attributes)
      assert_equal(false, form_class.new(:enabled => nil).enabled)
      form.enabled = false
      assert_equal(false, form.enabled)
      form.set_attributes({})
      assert_equal(true, form.enabled)
    end

    it "accepts a false default even when the attribute is required and allows nil" do
      form_class.attribute(:enabled, :type => :boolean, :default => false, :required => true, :allow_nil => true)
      assert_equal(false, form_class.new.enabled)
      assert_equal(false, form_class.new(:enabled => nil).enabled)
    end

    it "evaluates a default block in the form only when needed" do
      form_class.attribute(:enabled, :type => :boolean) { active }
      form_class.attribute(:active, :type => :boolean)
      assert_equal(true, form_class.new(:active => true).enabled)
      assert_equal(false, form_class.new(:active => true, :enabled => false).enabled)
    end

    it "still requires a boolean without a default" do
      form_class.attribute(:enabled, :type => :boolean, :required => true)
      assert_raises(Gourami::RequiredAttributeError) { form_class.new }
      assert_equal(false, form_class.new(:enabled => false).enabled)
    end
  end

  describe ".plugin" do
    it "mixes in ClassMethods, InstanceMethods, and calls apply then configure" do
      calls = []

      plugin_module = Module.new do
        define_singleton_method(:apply) { |model, *args| calls << [:apply, model, args] }
        define_singleton_method(:configure) { |model, *args| calls << [:configure, model, args] }

        const_set(:ClassMethods, Module.new { define_method(:hello) { "hi" } })
        const_set(:InstanceMethods, Module.new { define_method(:world) { "earth" } })
      end

      form_class = Class.new(Gourami::Form) do
        plugin(plugin_module, :some_arg)
      end

      assert_equal("hi", form_class.hello)
      assert_equal("earth", form_class.new.world)
      assert_equal([[:apply, form_class, [:some_arg]], [:configure, form_class, [:some_arg]]], calls)
    end

    it "passes the block through to apply and configure" do
      apply_block_result = nil
      configure_block_result = nil

      plugin_module = Module.new do
        define_singleton_method(:apply) { |_model, &block| apply_block_result = block.call }
        define_singleton_method(:configure) { |_model, &block| configure_block_result = block.call }
      end

      Class.new(Gourami::Form) do
        plugin(plugin_module) { "block result" }
      end

      assert_equal("block result", apply_block_result)
      assert_equal("block result", configure_block_result)
    end

    it "resolves a Symbol to Gourami::Plugins::CamelizedName and requires gourami/plugins/name" do
      form_class = Class.new(Gourami::Form) do
        plugin :sanitize

        attribute :bio, :type => :sanitized_string
      end

      form = form_class.new(:bio => "<script>alert(1)</script><p>ok</p>")

      assert_equal("<p>ok</p>", form.bio)
    end
  end
end
