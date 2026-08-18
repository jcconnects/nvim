return {
  settings = {
    terraform = {
      validation = {
        enableEnhancedValidation = true,
      },
    },
    ['terraform-ls'] = {
      experimentalFeatures = {
        validateOnSave = true,
        prefillRequiredFields = true,
      },
    },
  },
}
