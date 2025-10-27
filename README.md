# README

Here are all the important steps and information about what I used to create this test project.

## To test the application
``` ruby
s1 = Stock.find_by(abbr: "AAPL") || Stock.create(name: "Apple Inc.", abbr: "AAPL")
s2 = Stock.find_by(abbr: "MSFT") || Stock.create(name: "Microsoft Corp.", abbr: "MSFT")
s3 = Stock.find_by(abbr: "AMZN") || Stock.create(name: "Amazon.com Inc.", abbr: "AMZN")

p = Portfolio.first || Portfolio.create(name: "My Portfolio", cash: 10000)

a1 = Allocation.find_by(portfolio: p, stock: s1) || Allocation.create(portfolio: p, stock: s1, target_weight: 0.5)
a2 = Allocation.find_by(portfolio: p, stock: s2) || Allocation.create(portfolio: p, stock: s2, target_weight: 0.3)
a3 = Allocation.find_by(portfolio: p, stock: s3) || Allocation.create(portfolio: p, stock: s3, target_weight: 0.2)

p.rebalance
## Output example:
# Portfolio My Portfolio: Need to buy 2 units of AMZN
# Portfolio My Portfolio: Need to buy 4 units of AAPL
# Portfolio My Portfolio: Need to buy 3 units of MSFT
# =>
# [{:stock_id=>1, :stock_abbr=>"AAPL", :trade_type=>"buy", :units=>5},
#  {:stock_id=>2, :stock_abbr=>"MSFT", :trade_type=>"buy", :units=>2},
#  {:stock_id=>3, :stock_abbr=>"AMZN", :trade_type=>"buy", :units=>2}]

p.rebalance! # Execute the trades (this may be different depending on stock prices)

a1.update(target_weight: 0.15)
a2.update(target_weight: 0.45)
a3.update(target_weight: 0.40)

p.rebalance
## Output example:
# Portfolio My Portfolio: Need to buy 2 units of MSFT
# Portfolio My Portfolio: Need to buy 3 units of AMZN
# Portfolio My Portfolio: Need to sell 4 units of AAPL
# =>
# [{:stock_id=>2, :stock_abbr=>"MSFT", :trade_type=>"buy", :units=>2},
#  {:stock_id=>3, :stock_abbr=>"AMZN", :trade_type=>"buy", :units=>3},
#  {:stock_id=>1, :stock_abbr=>"AAPL", :trade_type=>"sell", :units=>4}]

p.rebalance! # Execute the trades
```


## Creation and generation
``` bash
rails new fintual-test -d postgresql
rails g model Portfolio name:string cash:decimal
rails g model Stock name:string abbr:string
rails g model Allocation portfolio:references stock:references target_weight:decimal
# I think name "Transaction" is a reserved word in Rails, so I named it Trade instead
rails g model Trade portfolio:references stock:references quantity:integer price:decimal trade_type:string
```
You can find a relational diagram of the models in `erd.pdf` (generated using `rails-erd` gem).

## LLM conversation (ChatGPT-5)
I decided not to use an LLM to build and develop the main logic of the application, since it's an interview test. I have no doubts that I could have completely relied on it to build the whole project.

However, I did use it to get help distributing the remainder on target_balance method in `app/models/portfolio.rb`, you can find the full conversation in `llm_conversation.pdf` on the root folder of the project.