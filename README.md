# Free APIs in Zig

A collection of small Zig programs that consume free public APIs. The goal is to provide simple, readable examples for people learning Zig who want to see how to make HTTP requests, parse JSON, handle command-line arguments, and work with external processes.

Built and tested with Zig 0.16.

![Fun APIs](Fun-APIs.jpeg)

## What's in here

### API Clients

| Script | API | What it does |
|---|---|---|
| `pokemon.zig` | [PokeAPI](https://pokeapi.co/api/v2/pokemon/) | Fetches pokemon data and renders the sprite in the terminal using chafa |
| `facts.zig` | [Useless Facts](https://uselessfacts.jsph.pl/api/v2/facts/random) | Prints a random useless fact |
| `jokes.zig` | [Official Joke API](https://official-joke-api.appspot.com/random_joke) | Prints a random joke (setup + punchline) |
| `quotes.zig` | [ZenQuotes](https://zenquotes.io/api/random) | Prints a random quote |

### Cyphers

| Script | What it does |
|---|---|
| `cyphers/cesar.zig` | Caesar cipher encoder/decoder. Positive key encodes, negative key decodes |
| `cyphers/base64.zig` | Base64 encoder/decoder |

## Requirements

- [Zig 0.16](https://ziglang.org/download/)
- `chafa` and `wget` (only for `pokemon.zig`)

## Usage

Each script is a standalone Zig program. Build and run with:

```
zig build-exe pokemon.zig && ./pokemon pikachu
zig build-exe facts.zig && ./facts
zig build-exe jokes.zig && ./jokes
zig build-exe cyphers/cesar.zig && ./cyphers/cesar hello 3
```

Or run directly with:

```
zig run pokemon.zig -- pikachu
zig run facts.zig
zig run jokes.zig
zig run cyphers/cesar.zig -- hello 3
```

## Free APIs worth checking out

| Category | API | Endpoint |
|---|---|---|
| Testing | JSONPlaceholder | https://jsonplaceholder.typicode.com/posts |
| Weather | Open-Meteo | https://api.open-meteo.com/v1/forecast |
| IP Info | IPAPI | https://ipapi.co/json/ |
| Cats | The Cat API | https://api.thecatapi.com/v1/images/search |
| Dogs | Dog CEO | https://dog.ceo/api/breeds/image/random |
| Pokemon | PokeAPI | https://pokeapi.co/api/v2/pokemon/1 |
| Jokes | Official Joke API | https://official-joke-api.appspot.com/random_joke |
| Facts | Useless Facts | https://uselessfacts.jsph.pl/api/v2/facts/random |
| Numbers | Numbers API | http://numbersapi.com/random |
| Images | Lorem Picsum | https://picsum.photos/200/300 |
| Currency | Frankfurter | https://api.frankfurter.app/latest |
| Word of Day | Wordnik | https://wordoftheday.freeapi.me/ |
