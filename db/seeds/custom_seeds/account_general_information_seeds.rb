ActiveRecord::Base.connection.execute("
  UPDATE accounts
  SET gender = account_general_informations.gender
  FROM account_general_informations
  WHERE accounts.id = account_general_informations.account_id
")